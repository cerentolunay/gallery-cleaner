import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import '../../../core/result.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import '../domain/decision_repository.dart';
import '../domain/review_repository.dart';

final class DriftReviewRepository implements ReviewRepository {
  const DriftReviewRepository({required this.database, required this.clock});
  final AppDatabase database;
  final Clock clock;

  @override
  Future<Result<ReviewPage>> page(
    ReviewRequest request, {
    int limit = 50,
  }) async {
    if (limit < 1 ||
        limit > 50 ||
        request.after < -1 ||
        (request.after >= 0 && request.revision == null)) {
      return const Failed(Failure.invalidCursor);
    }
    try {
      return Success(
        await database.transaction(() async {
          final summary = await _summary(request.sessionId);
          if (request.revision != null &&
              request.revision != summary.revision) {
            throw const _ReviewFailure(Failure.staleRevision);
          }
          final rows = await database
              .customSelect(
                'SELECT m.*, s.ordinal FROM session_item s '
                'JOIN media_ref m ON m.id=s.media_id WHERE s.session_id=? '
                "AND s.decision='candidate' AND s.ordinal>? ORDER BY s.ordinal LIMIT ?",
                variables: [
                  Variable<String>(request.sessionId),
                  Variable<int>(request.after),
                  Variable<int>(limit + 1),
                ],
              )
              .get();
          return ReviewPage(
            summary: summary,
            hasMore: rows.length > limit,
            items: rows
                .take(limit)
                .map(
                  (r) => ReviewItem(
                    ordinal: r.read<int>('ordinal'),
                    stored: _media(r),
                  ),
                )
                .toList(),
          );
        }),
      );
    } on _ReviewFailure catch (e) {
      return Failed(e.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  Future<ReviewSummary> _summary(String id) async {
    final session = await (database.select(
      database.cleaningSessions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (session == null || session.status != 'review') {
      throw const _ReviewFailure(Failure.invalidSessionState);
    }
    final blocked = await database
        .customSelect(
          'SELECT 1 FROM trash_operation WHERE session_id=? OR finished_at IS NULL LIMIT 1',
          variables: [Variable<String>(id)],
        )
        .get();
    final row = await database
        .customSelect(
          'SELECT COUNT(*) AS n, COALESCE(SUM(m.bytes),0) AS b, '
          'COALESCE(SUM(m.bytes IS NULL),0) AS u FROM session_item s '
          'JOIN media_ref m ON m.id=s.media_id '
          "WHERE s.session_id=? AND s.decision='candidate'",
          variables: [Variable<String>(id)],
        )
        .getSingle();
    return ReviewSummary(
      sessionId: id,
      revision: session.revision,
      count: row.read<int>('n'),
      knownBytes: row.read<int>('b'),
      unknownSizes: row.read<int>('u'),
      editable: blocked.isEmpty,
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
          final existing = await database
              .customSelect(
                'SELECT e.*, m.platform,m.native_id,m.volume FROM decision_event e '
                'JOIN media_ref m ON m.id=e.media_id WHERE e.event_id LIKE ?',
                variables: [Variable<String>('${command.eventId}:%')],
              )
              .get();
          final kind = command.mediaId == null ? 'all' : 'one';
          if (existing.isNotEmpty) {
            if (existing.any(
                  (r) =>
                      r.read<String>('session_id') != command.sessionId ||
                      !r
                          .read<String>('event_id')
                          .startsWith('${command.eventId}:$kind:') ||
                      r.readNullable<String>('previous_decision') !=
                          'candidate' ||
                      r.readNullable<String>('new_decision') != 'keep' ||
                      r.readNullable<String>('undo_target') != null ||
                      (command.mediaId != null &&
                          _identity(r) != command.mediaId),
                ) ||
                (command.mediaId != null && existing.length != 1)) {
              throw const _ReviewFailure(Failure.eventConflict);
            }
            return ReviewReceipt(
              eventId: command.eventId,
              changed: existing.length,
            );
          }
          _fence(isCurrent);
          final summary = await _summary(command.sessionId);
          if (!summary.editable) throw const _ReviewFailure(Failure.busy);
          if (summary.revision != command.revision) {
            throw const _ReviewFailure(Failure.staleRevision);
          }
          final variables = <Variable<Object>>[
            Variable<String>(command.sessionId),
          ];
          var predicate = '';
          if (command.mediaId case final media?) {
            predicate = ' AND m.platform=? AND m.native_id=? AND m.volume=?';
            variables.addAll([
              Variable<String>(media.platform.name),
              Variable<String>(media.nativeId),
              Variable<String>(media.volume),
            ]);
          }
          final countRow = await database
              .customSelect(
                'SELECT COUNT(*) AS n FROM session_item s JOIN media_ref m ON m.id=s.media_id '
                "WHERE s.session_id=? AND s.decision='candidate'$predicate",
                variables: variables,
              )
              .getSingle();
          final count = countRow.read<int>('n');
          if (count == 0) throw const _ReviewFailure(Failure.emptySelection);
          final next =
              (await database
                      .customSelect(
                        'SELECT COALESCE(MAX(sequence),-1)+1 AS n FROM decision_event WHERE session_id=?',
                        variables: [Variable<String>(command.sessionId)],
                      )
                      .getSingle())
                  .read<int>('n');
          final now = clock.now().toUtc();
          // Bounded metadata pages; all event/item changes still share one TX.
          var after = -1, sequence = next, written = 0;
          while (true) {
            final rows = await database
                .customSelect(
                  'SELECT s.media_id,s.ordinal FROM session_item s JOIN media_ref m ON m.id=s.media_id '
                  "WHERE s.session_id=? AND s.decision='candidate'$predicate "
                  'AND s.ordinal>? ORDER BY s.ordinal LIMIT 50',
                  variables: [...variables, Variable<int>(after)],
                )
                .get();
            if (rows.isEmpty) break;
            for (final row in rows) {
              _fence(isCurrent);
              final ordinal = row.read<int>('ordinal');
              final media = row.read<String>('media_id');
              await database
                  .into(database.decisionEvents)
                  .insert(
                    DecisionEventsCompanion.insert(
                      eventId: '${command.eventId}:$kind:$ordinal',
                      sessionId: command.sessionId,
                      mediaId: media,
                      previousDecision: const Value('candidate'),
                      newDecision: const Value('keep'),
                      sequence: sequence++,
                      createdAt: now,
                    ),
                  );
              _fence(isCurrent);
              final changed =
                  await (database.update(database.sessionItems)..where(
                        (t) =>
                            t.sessionId.equals(command.sessionId) &
                            t.mediaId.equals(media) &
                            t.decision.equals('candidate'),
                      ))
                      .write(
                        const SessionItemsCompanion(decision: Value('keep')),
                      );
              if (changed != 1) {
                throw const _ReviewFailure(Failure.staleRevision);
              }
              after = ordinal;
              written++;
            }
          }
          if (written != count) {
            throw const _ReviewFailure(Failure.staleRevision);
          }
          _fence(isCurrent);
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
          return ReviewReceipt(eventId: command.eventId, changed: count);
        }),
      );
    } on _ReviewFailure catch (e) {
      return Failed(e.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  static MediaId _identity(QueryRow r) => MediaId(
    platform: MediaPlatform.values.byName(r.read<String>('platform')),
    nativeId: r.read<String>('native_id'),
    volume: r.read<String>('volume'),
  );
  static MediaRef _media(QueryRow r) => MediaRef(
    id: _identity(r),
    width: r.readNullable<int>('width'),
    height: r.readNullable<int>('height'),
    bytes: r.readNullable<int>('bytes'),
    isFavorite: switch (r.readNullable<int>('favorite')) {
      null => null,
      final value => value != 0,
    },
  );
  static void _fence(DecisionGuard guard) {
    if (!guard()) throw const _ReviewFailure(Failure.galleryUnavailable);
  }
}

final class _ReviewFailure implements Exception {
  const _ReviewFailure(this.failure);
  final Failure failure;
}
