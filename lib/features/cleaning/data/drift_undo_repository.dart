import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import '../../../core/result.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../gallery/domain/gallery_repository.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import '../domain/decision_repository.dart';
import '../domain/swipe_decision.dart';
import '../domain/undo_repository.dart';

/// Undo is an append-only compensation, never reversal of a native operation.
final class DriftUndoRepository implements UndoRepository {
  const DriftUndoRepository({
    required this.database,
    required this.gallery,
    required this.clock,
  });
  final AppDatabase database;
  final GalleryRepository gallery;
  final Clock clock;

  @override
  Future<Result<UndoTarget?>> latest(String sessionId) async {
    try {
      final target = await database.transaction(() => _latest(sessionId));
      return Success(target?.value);
    } on _UndoFailure catch (failure) {
      return Failed(failure.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  @override
  Future<Result<UndoReceipt>> undo(
    UndoCommand command, {
    required DecisionGuard isCurrent,
  }) async {
    if (!command.valid) return const Failed(Failure.eventConflict);
    try {
      final replay = await database.transaction(() => _replay(command));
      if (replay != null) return Success(replay);
      _fence(isCurrent);
      final prepared = await database.transaction(
        () => _latest(command.sessionId),
      );
      _checkTarget(prepared, command);
      // Ordinary swipe compensation restores NULL. If another decision type
      // previously held CANDIDATE, restoring it still obeys fresh favorite policy.
      if (prepared!.value.previousDecision == SwipeDecision.candidate) {
        final media = await gallery.resolve(prepared.value.mediaId);
        _fence(isCurrent);
        if (media is! Success<MediaRef?> ||
            media.value == null ||
            media.value!.id != prepared.value.mediaId) {
          return const Failed(Failure.galleryUnavailable);
        }
        if (media.value!.isFavorite != false) {
          return const Failed(Failure.favoriteProtected);
        }
      }
      final receipt = await database.transaction(() async {
        final replay = await _replay(command);
        if (replay != null) return replay;
        _fence(isCurrent);
        final target = await _latest(command.sessionId);
        _checkTarget(target, command);
        final value = target!.value;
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
                mediaId: target.canonicalId,
                previousDecision: Value(value.decision.name),
                newDecision: Value(value.previousDecision?.name),
                sequence: sequence,
                createdAt: now,
                undoTarget: Value(value.eventId),
              ),
            );
        _fence(isCurrent);
        final changed =
            await (database.update(database.sessionItems)..where(
                  (t) =>
                      t.sessionId.equals(command.sessionId) &
                      t.mediaId.equals(target.canonicalId) &
                      t.decision.equals(value.decision.name),
                ))
                .write(
                  SessionItemsCompanion(
                    decision: Value(value.previousDecision?.name),
                  ),
                );
        if (changed != 1) throw const _UndoFailure(Failure.invalidCursor);
        _fence(isCurrent);
        final changedSession =
            await (database.update(database.cleaningSessions)..where(
                  (t) =>
                      t.id.equals(command.sessionId) &
                      t.revision.equals(command.revision) &
                      t.status.equals(target.status),
                ))
                .write(
                  CleaningSessionsCompanion(
                    cursor: value.eventId.startsWith('r1:')
                        ? const Value.absent()
                        : Value(value.ordinal),
                    revision: Value(command.revision + 1),
                    status: Value(
                      target.status == 'review' &&
                              !value.eventId.startsWith('r1:')
                          ? 'active'
                          : target.status,
                    ),
                    updatedAt: Value(now),
                  ),
                );
        if (changedSession != 1) {
          throw const _UndoFailure(Failure.staleRevision);
        }
        _fence(isCurrent);
        return UndoReceipt(
          eventId: command.eventId,
          targetEventId: value.eventId,
          sequence: sequence,
        );
      });
      return Success(receipt);
    } on _UndoFailure catch (failure) {
      return Failed(failure.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  Future<_UndoRow?> _latest(String sessionId) async {
    final session = await (database.select(
      database.cleaningSessions,
    )..where((t) => t.id.equals(sessionId))).getSingleOrNull();
    if (session == null ||
        !['active', 'paused', 'review'].contains(session.status)) {
      return null;
    }
    final operations = await database
        .customSelect(
          'SELECT 1 FROM trash_operation WHERE session_id = ? '
          'OR finished_at IS NULL LIMIT 1',
          variables: [Variable<String>(sessionId)],
        )
        .get();
    if (operations.isNotEmpty) return null;
    final rows = await database
        .customSelect(
          'SELECT e.*, s.ordinal, s.decision AS current_decision, '
          'm.platform, m.native_id, m.volume FROM decision_event e '
          'JOIN session_item s ON s.session_id = e.session_id AND s.media_id = e.media_id '
          'JOIN media_ref m ON m.id = e.media_id '
          'WHERE e.session_id = ? AND e.undo_target IS NULL AND e.new_decision IS NOT NULL '
          'AND NOT EXISTS (SELECT 1 FROM decision_event u WHERE u.undo_target = e.event_id) '
          "AND e.event_id NOT GLOB 'r1:*' "
          'AND NOT EXISTS (SELECT 1 FROM decision_event r WHERE r.session_id = e.session_id '
          "AND r.media_id = e.media_id AND r.event_id GLOB 'r1:*' AND r.sequence > e.sequence) "
          'ORDER BY e.sequence DESC LIMIT 1',
          variables: [Variable<String>(sessionId)],
        )
        .get();
    if (rows.isEmpty) return null;
    final row = rows.single;
    final decision = row.read<String>('new_decision');
    if (row.readNullable<String>('current_decision') != decision) {
      throw const _UndoFailure(Failure.invalidSessionState);
    }
    final previous = row.readNullable<String>('previous_decision');
    return _UndoRow(
      UndoTarget(
        sessionId: sessionId,
        eventId: row.read<String>('event_id'),
        mediaId: MediaId(
          platform: MediaPlatform.values.byName(row.read<String>('platform')),
          nativeId: row.read<String>('native_id'),
          volume: row.read<String>('volume'),
        ),
        ordinal: row.read<int>('ordinal'),
        revision: session.revision,
        decision: SwipeDecision.values.byName(decision),
        previousDecision: previous == null
            ? null
            : SwipeDecision.values.byName(previous),
      ),
      row.read<String>('media_id'),
      session.status,
    );
  }

  Future<UndoReceipt?> _replay(UndoCommand command) async {
    final row = await (database.select(
      database.decisionEvents,
    )..where((t) => t.eventId.equals(command.eventId))).getSingleOrNull();
    if (row == null) return null;
    final original = await (database.select(
      database.decisionEvents,
    )..where((t) => t.eventId.equals(command.targetEventId))).getSingleOrNull();
    if (row.sessionId != command.sessionId ||
        row.undoTarget != command.targetEventId ||
        original == null ||
        original.sessionId != command.sessionId ||
        original.undoTarget != null ||
        row.mediaId != original.mediaId ||
        row.previousDecision != original.newDecision ||
        row.newDecision != original.previousDecision) {
      throw const _UndoFailure(Failure.eventConflict);
    }
    return UndoReceipt(
      eventId: command.eventId,
      targetEventId: command.targetEventId,
      sequence: row.sequence,
    );
  }

  static void _checkTarget(_UndoRow? target, UndoCommand command) {
    if (target == null) throw const _UndoFailure(Failure.invalidSessionState);
    if (target.value.revision != command.revision ||
        target.value.eventId != command.targetEventId) {
      throw const _UndoFailure(Failure.staleRevision);
    }
  }

  static void _fence(DecisionGuard guard) {
    if (!guard()) throw const _UndoFailure(Failure.galleryUnavailable);
  }
}

final class _UndoRow {
  const _UndoRow(this.value, this.canonicalId, this.status);
  final UndoTarget value;
  final String canonicalId, status;
}

final class _UndoFailure implements Exception {
  const _UndoFailure(this.failure);
  final Failure failure;
}
