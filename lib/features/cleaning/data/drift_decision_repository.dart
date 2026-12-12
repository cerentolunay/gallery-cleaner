import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import '../../../core/result.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../gallery/domain/gallery_repository.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import '../domain/decision_repository.dart';
import '../domain/swipe_decision.dart';

/// Gallery IO precedes the transaction. The event, membership decision and
/// session CAS commit together; errors after any write throw to force rollback.
final class DriftDecisionRepository implements DecisionRepository {
  const DriftDecisionRepository({
    required this.database,
    required this.gallery,
    required this.clock,
  });
  final AppDatabase database;
  final GalleryRepository gallery;
  final Clock clock;

  @override
  Future<Result<DecisionReceipt>> record(
    DecisionCommand command, {
    required DecisionGuard isCurrent,
  }) async {
    if (!command.valid) return const Failed(Failure.eventConflict);
    try {
      final existing = await database.transaction(() => _replay(command));
      if (existing != null) return Success(existing);
      _fence(isCurrent);
      final resolved = await gallery.resolve(command.mediaId);
      _fence(isCurrent);
      if (resolved is! Success<MediaRef?> ||
          resolved.value == null ||
          resolved.value!.id != command.mediaId) {
        return const Failed(Failure.galleryUnavailable);
      }
      final favorite = resolved.value!.isFavorite;
      if (command.decision == SwipeDecision.candidate && favorite != false) {
        return const Failed(Failure.favoriteProtected);
      }
      final receipt = await database.transaction(() async {
        final replay = await _replay(command);
        if (replay != null) return replay;
        _fence(isCurrent);
        final session = await (database.select(
          database.cleaningSessions,
        )..where((t) => t.id.equals(command.sessionId))).getSingleOrNull();
        if (session == null ||
            session.status != 'active' ||
            session.cursor == null) {
          throw const _DecisionFailure(Failure.invalidSessionState);
        }
        if (session.revision != command.revision) {
          throw const _DecisionFailure(Failure.staleRevision);
        }
        final blocked = await database
            .customSelect(
              'SELECT 1 FROM trash_operation WHERE finished_at IS NULL LIMIT 1',
            )
            .get();
        if (blocked.isNotEmpty) throw const _DecisionFailure(Failure.busy);
        final items = await database
            .customSelect(
              'SELECT s.media_id, s.decision, m.platform, m.native_id, m.volume '
              'FROM session_item s JOIN media_ref m ON m.id = s.media_id '
              'WHERE s.session_id = ? AND s.ordinal = ? LIMIT 1',
              variables: [
                Variable<String>(command.sessionId),
                Variable<int>(session.cursor!),
              ],
            )
            .get();
        if (items.isEmpty ||
            !_sameMedia(items.single, command.mediaId) ||
            items.single.readNullable<String>('decision') != null) {
          throw const _DecisionFailure(Failure.invalidCursor);
        }
        final canonicalId = items.single.read<String>('media_id');
        final next = await database
            .customSelect(
              'SELECT ordinal FROM session_item WHERE session_id = ? '
              'AND ordinal > ? AND decision IS NULL ORDER BY ordinal LIMIT 1',
              variables: [
                Variable<String>(command.sessionId),
                Variable<int>(session.cursor!),
              ],
            )
            .get();
        final nextCursor = next.isEmpty
            ? null
            : next.single.read<int>('ordinal');
        final row = await database
            .customSelect(
              'SELECT COALESCE(MAX(sequence), -1) + 1 AS n FROM decision_event '
              'WHERE session_id = ?',
              variables: [Variable<String>(command.sessionId)],
            )
            .getSingle();
        final sequence = row.read<int>('n');
        final now = clock.now().toUtc();
        _fence(isCurrent);
        await database
            .into(database.decisionEvents)
            .insert(
              DecisionEventsCompanion.insert(
                eventId: command.eventId,
                sessionId: command.sessionId,
                mediaId: canonicalId,
                newDecision: Value(command.decision.name),
                sequence: sequence,
                createdAt: now,
              ),
            );
        _fence(isCurrent);
        final changed =
            await (database.update(database.sessionItems)..where(
                  (t) =>
                      t.sessionId.equals(command.sessionId) &
                      t.mediaId.equals(canonicalId) &
                      t.decision.isNull(),
                ))
                .write(
                  SessionItemsCompanion(decision: Value(command.decision.name)),
                );
        if (changed != 1) throw const _DecisionFailure(Failure.invalidCursor);
        await (database.update(database.mediaRefs)
              ..where((t) => t.id.equals(canonicalId)))
            .write(MediaRefsCompanion(favorite: Value(favorite)));
        _fence(isCurrent);
        final updated =
            await (database.update(database.cleaningSessions)..where(
                  (t) =>
                      t.id.equals(command.sessionId) &
                      t.revision.equals(command.revision) &
                      t.status.equals('active') &
                      t.cursor.equals(session.cursor!),
                ))
                .write(
                  CleaningSessionsCompanion(
                    cursor: Value(nextCursor),
                    status: Value(nextCursor == null ? 'review' : 'active'),
                    revision: Value(command.revision + 1),
                    updatedAt: Value(now),
                  ),
                );
        if (updated != 1) throw const _DecisionFailure(Failure.staleRevision);
        _fence(isCurrent);
        return DecisionReceipt(eventId: command.eventId, sequence: sequence);
      });
      return Success(receipt);
    } on _DecisionFailure catch (failure) {
      return Failed(failure.failure);
    } catch (_) {
      // A lost commit acknowledgement is retried only with the same command ID.
      return const Failed(Failure.storageUnavailable);
    }
  }

  Future<DecisionReceipt?> _replay(DecisionCommand command) async {
    final rows = await database
        .customSelect(
          'SELECT e.*, m.platform, m.native_id, m.volume FROM decision_event e '
          'JOIN media_ref m ON m.id = e.media_id WHERE e.event_id = ? LIMIT 1',
          variables: [Variable<String>(command.eventId)],
        )
        .get();
    if (rows.isEmpty) return null;
    final row = rows.single;
    if (row.read<String>('session_id') != command.sessionId ||
        !_sameMedia(row, command.mediaId) ||
        row.readNullable<String>('new_decision') != command.decision.name ||
        row.readNullable<String>('previous_decision') != null ||
        row.readNullable<String>('undo_target') != null) {
      throw const _DecisionFailure(Failure.eventConflict);
    }
    return DecisionReceipt(
      eventId: command.eventId,
      sequence: row.read<int>('sequence'),
    );
  }

  static bool _sameMedia(QueryRow row, MediaId id) =>
      row.read<String>('platform') == id.platform.name &&
      row.read<String>('native_id') == id.nativeId &&
      row.read<String>('volume') == id.volume;

  static void _fence(DecisionGuard guard) {
    if (!guard()) throw const _DecisionFailure(Failure.galleryUnavailable);
  }
}

final class _DecisionFailure implements Exception {
  const _DecisionFailure(this.failure);
  final Failure failure;
}
