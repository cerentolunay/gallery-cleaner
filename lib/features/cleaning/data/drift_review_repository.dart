import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import '../../../core/result.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../gallery/domain/gallery_repository.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import '../domain/decision_repository.dart';
import '../domain/review_repository.dart';

/// Bounded reads and append-only edits. No native trash capability is held here.
final class DriftReviewRepository implements ReviewRepository {
  const DriftReviewRepository({
    required this.database,
    required this.gallery,
    required this.clock,
  });
  final AppDatabase database;
  final GalleryRepository gallery;
  final Clock clock;
  static const pageSize = 50;

  @override
  Future<Result<ReviewPage>> page(ReviewPageKey key) async {
    try {
      return Success(await database.transaction(() => _page(key)));
    } on _ReviewFailure catch (e) {
      return Failed(e.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  Future<bool> _blocked(String id) async =>
      (await database
              .customSelect(
                'SELECT 1 FROM trash_operation WHERE session_id = ? OR finished_at IS NULL LIMIT 1',
                variables: [Variable(id)],
              )
              .get())
          .isNotEmpty;

  Future<CleaningSessionRow> _session(String id, [int? revision]) async {
    final session = await (database.select(
      database.cleaningSessions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (session == null || session.status != 'review') {
      throw const _ReviewFailure(Failure.invalidSessionState);
    }
    if (revision != null && session.revision != revision) {
      throw const _ReviewFailure(Failure.staleRevision);
    }
    return session;
  }

  Future<ReviewPage> _page(ReviewPageKey key) async {
    if ((key.after ?? -1) < -1) {
      throw const _ReviewFailure(Failure.invalidCursor);
    }
    final session = await _session(key.sessionId, key.revision);
    final summary = await database
        .customSelect(
          "SELECT COUNT(*) AS n, COALESCE(SUM(m.bytes), 0) AS bytes, "
          "COUNT(*) - COUNT(m.bytes) AS unknown FROM session_item s "
          "JOIN media_ref m ON m.id = s.media_id WHERE s.session_id = ? "
          "AND s.decision = 'candidate'",
          variables: [Variable(key.sessionId)],
        )
        .getSingle();
    final rows = await _items(key.sessionId, key.after ?? -1, pageSize + 1);
    return ReviewPage(
      sessionId: key.sessionId,
      revision: session.revision,
      count: summary.read<int>('n'),
      knownBytes: summary.read<int>('bytes'),
      unknownSizes: summary.read<int>('unknown'),
      items: rows.take(pageSize).map(_item),
      nextAfter: rows.length > pageSize
          ? rows[pageSize - 1].read<int>('ordinal')
          : null,
      blocked: await _blocked(key.sessionId),
      hasRemainingPhotos: session.cursor != null,
    );
  }

  Future<List<QueryRow>> _items(String id, int after, int limit) => database
      .customSelect(
        'SELECT s.ordinal, s.media_id AS canonical_id, m.* FROM session_item s '
        'JOIN media_ref m ON m.id = s.media_id WHERE s.session_id = ? '
        "AND s.decision = 'candidate' AND s.ordinal > ? ORDER BY s.ordinal LIMIT ?",
        variables: [Variable(id), Variable(after), Variable(limit)],
      )
      .get();

  static ReviewItem _item(QueryRow row) {
    final captured = row.readNullable<int>('captured_at');
    final favorite = row.readNullable<int>('favorite');
    return ReviewItem(
      row.read<int>('ordinal'),
      MediaRef(
        id: MediaId(
          platform: MediaPlatform.values.byName(row.read<String>('platform')),
          nativeId: row.read<String>('native_id'),
          volume: row.read<String>('volume'),
        ),
        capturedAt: captured == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(captured, isUtc: true),
        width: row.readNullable<int>('width'),
        height: row.readNullable<int>('height'),
        bytes: row.readNullable<int>('bytes'),
        isFavorite: favorite == null ? null : favorite == 1,
      ),
    );
  }

  @override
  Future<Result<ReviewReceipt>> edit(
    ReviewCommand command, {
    required DecisionGuard isCurrent,
  }) async {
    if (!command.valid) return const Failed(Failure.eventConflict);
    try {
      return Success(
        await database.transaction(() async {
          final replay = await _replay(command);
          if (replay != null) return replay;
          _fence(isCurrent);
          await _session(command.sessionId, command.revision);
          if (await _blocked(command.sessionId)) {
            throw const _ReviewFailure(Failure.busy);
          }
          final sequence =
              (await database
                      .customSelect(
                        'SELECT COALESCE(MAX(sequence), -1) + 1 AS n FROM decision_event WHERE session_id = ?',
                        variables: [Variable(command.sessionId)],
                      )
                      .getSingle())
                  .read<int>('n');
          var affected = 0;
          var after = -1;
          final now = clock.now().toUtc();
          while (true) {
            final rows = await _items(command.sessionId, after, pageSize);
            if (rows.isEmpty) break;
            for (final row in rows) {
              after = row.read<int>('ordinal');
              if (command.edit == ReviewEdit.remove &&
                  _item(row).media.id != command.mediaId) {
                continue;
              }
              _fence(isCurrent);
              final canonical = row.read<String>('canonical_id');
              await database
                  .into(database.decisionEvents)
                  .insert(
                    DecisionEventsCompanion.insert(
                      eventId: '${command.eventId}:${command.edit.name}:$after',
                      sessionId: command.sessionId,
                      mediaId: canonical,
                      previousDecision: const Value('candidate'),
                      newDecision: const Value('keep'),
                      sequence: sequence + affected,
                      createdAt: now,
                    ),
                  );
              final changed =
                  await (database.update(database.sessionItems)..where(
                        (t) =>
                            t.sessionId.equals(command.sessionId) &
                            t.mediaId.equals(canonical) &
                            t.decision.equals('candidate'),
                      ))
                      .write(
                        const SessionItemsCompanion(decision: Value('keep')),
                      );
              if (changed != 1) {
                throw const _ReviewFailure(Failure.staleRevision);
              }
              affected++;
              _fence(isCurrent);
            }
            if (rows.length < pageSize ||
                (command.edit == ReviewEdit.remove && affected == 1)) {
              break;
            }
          }
          if (affected == 0) throw const _ReviewFailure(Failure.emptySelection);
          final changed =
              await (database.update(database.cleaningSessions)..where(
                    (t) =>
                        t.id.equals(command.sessionId) &
                        t.revision.equals(command.revision) &
                        t.status.equals('review'),
                  ))
                  .write(
                    CleaningSessionsCompanion(
                      revision: Value(command.revision + 1),
                      updatedAt: Value(now),
                    ),
                  );
          if (changed != 1) throw const _ReviewFailure(Failure.staleRevision);
          _fence(isCurrent);
          return ReviewReceipt(command.eventId, affected);
        }),
      );
    } on _ReviewFailure catch (e) {
      return Failed(e.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  Future<ReviewReceipt?> _replay(ReviewCommand command) async {
    // Aggregate in SQLite: a clear receipt never loads the entire event batch.
    final target = command.mediaId;
    final identity = target == null
        ? ''
        : ' AND m.platform = ? AND m.native_id = ? AND m.volume = ?';
    final row = await database
        .customSelect(
          'SELECT COUNT(*) AS n, COALESCE(SUM(CASE WHEN e.session_id = ? '
          "AND e.previous_decision = 'candidate' AND e.new_decision = 'keep' "
          'AND e.undo_target IS NULL AND e.event_id GLOB ?$identity '
          'THEN 0 ELSE 1 END), 0) AS invalid FROM decision_event e '
          'JOIN media_ref m ON m.id = e.media_id WHERE e.event_id GLOB ?',
          variables: [
            Variable(command.sessionId),
            Variable('${command.eventId}:${command.edit.name}:[0-9]*'),
            if (target != null) ...[
              Variable(target.platform.name),
              Variable(target.nativeId),
              Variable(target.volume),
            ],
            Variable('${command.eventId}:*'),
          ],
        )
        .getSingle();
    final count = row.read<int>('n');
    if (count == 0) return null;
    if (row.read<int>('invalid') != 0 ||
        (command.edit == ReviewEdit.remove && count != 1)) {
      throw const _ReviewFailure(Failure.eventConflict);
    }
    return ReviewReceipt(command.eventId, count);
  }

  @override
  Future<Result<ReviewSelection>> prepare(
    String sessionId,
    int revision, {
    required DecisionGuard isCurrent,
  }) async {
    try {
      final eligible = <MediaRef>[];
      var protected = 0;
      var missing = 0;
      int? after;
      do {
        _fence(isCurrent);
        final page = await database.transaction(
          () => _page((sessionId: sessionId, after: after, revision: revision)),
        );
        if (page.blocked) throw const _ReviewFailure(Failure.busy);
        for (final item in page.items) {
          _fence(isCurrent);
          final fresh = await gallery.resolve(item.media.id);
          _fence(isCurrent);
          if (fresh is! Success<MediaRef?>) {
            throw const _ReviewFailure(Failure.galleryUnavailable);
          }
          if (fresh.value == null) {
            missing++;
          } else if (fresh.value!.id != item.media.id) {
            throw const _ReviewFailure(Failure.galleryUnavailable);
          } else if (fresh.value!.isFavorite != false) {
            protected++;
          } else {
            eligible.add(fresh.value!);
          }
        }
        after = page.nextAfter;
      } while (after != null);
      await database.transaction(() async {
        _fence(isCurrent);
        await _session(sessionId, revision);
        if (await _blocked(sessionId)) throw const _ReviewFailure(Failure.busy);
        _fence(isCurrent);
      });
      return Success(
        ReviewSelection(
          sessionId: sessionId,
          revision: revision,
          items: eligible,
          protectedCount: protected,
          missingCount: missing,
        ),
      );
    } on _ReviewFailure catch (e) {
      return Failed(e.failure);
    } catch (_) {
      return const Failed(Failure.galleryUnavailable);
    }
  }

  static void _fence(DecisionGuard guard) {
    if (!guard()) throw const _ReviewFailure(Failure.galleryUnavailable);
  }
}

final class _ReviewFailure implements Exception {
  const _ReviewFailure(this.failure);
  final Failure failure;
}
