import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import '../../../core/result.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../gallery/domain/media_id.dart';
import '../domain/decision_repository.dart';
import '../domain/review_repository.dart';
import '../domain/trash_operation_repository.dart';
import '../domain/trash_result.dart';

/// Existing v1 tables: aggregate `t1:<nonce>`, child `<aggregate>.b<8 hex>`.
/// Only children contain items and only child IDs reach the native gateway.
final class DriftTrashOperationRepository implements TrashOperationRepository {
  const DriftTrashOperationRepository({
    required this.database,
    required this.clock,
  });
  final AppDatabase database;
  final Clock clock;
  static const batchSize = 100;
  static final _rootPattern = RegExp(r'^t1:[0-9a-f]{32}$');
  static final _childPattern = RegExp(r'^(t1:[0-9a-f]{32})\.b[0-9a-f]{8}$');

  @override
  Future<Result<TrashPlan>> begin(
    String operationId,
    ReviewSnapshot snapshot, {
    required DecisionGuard isCurrent,
  }) => _transaction(() async {
    if (!_rootPattern.hasMatch(operationId) ||
        snapshot.media.isEmpty ||
        snapshot.media.toSet().length != snapshot.media.length) {
      throw const _TrashFailure(Failure.eventConflict);
    }
    _fence(isCurrent);
    final blocked = await database
        .customSelect(
          'SELECT 1 FROM trash_operation WHERE session_id=? OR finished_at IS NULL LIMIT 1',
          variables: [Variable<String>(snapshot.sessionId)],
        )
        .get();
    if (blocked.isNotEmpty) throw const _TrashFailure(Failure.busy);
    final session = await (database.select(
      database.cleaningSessions,
    )..where((t) => t.id.equals(snapshot.sessionId))).getSingleOrNull();
    if (session == null || session.status != 'review') {
      throw const _TrashFailure(Failure.invalidSessionState);
    }
    if (session.revision != snapshot.revision) {
      throw const _TrashFailure(Failure.staleRevision);
    }
    final now = clock.now().toUtc();
    await database
        .into(database.trashOperations)
        .insert(
          TrashOperationsCompanion.insert(
            id: operationId,
            sessionId: snapshot.sessionId,
            state: 'REQUESTED',
            requestedAt: now,
          ),
        );
    final batches = <TrashBatch>[];
    var after = -1, offset = 0;
    while (true) {
      _fence(isCurrent);
      final rows = await database
          .customSelect(
            'SELECT m.id,m.platform,m.native_id,m.volume,s.ordinal FROM session_item s '
            'JOIN media_ref m ON m.id=s.media_id WHERE s.session_id=? '
            "AND s.decision='candidate' AND s.ordinal>? ORDER BY s.ordinal LIMIT 100",
            variables: [
              Variable<String>(snapshot.sessionId),
              Variable<int>(after),
            ],
          )
          .get();
      if (rows.isEmpty) break;
      final child =
          '$operationId.b${batches.length.toRadixString(16).padLeft(8, '0')}';
      final media = <MediaId>[];
      await database
          .into(database.trashOperations)
          .insert(
            TrashOperationsCompanion.insert(
              id: child,
              sessionId: snapshot.sessionId,
              state: 'STAGED',
              requestedAt: now,
            ),
          );
      await database.batch((batch) {
        for (final row in rows) {
          final id = _identity(row);
          if (offset >= snapshot.media.length ||
              snapshot.media[offset++] != id) {
            throw const _TrashFailure(Failure.staleRevision);
          }
          media.add(id);
          batch.insert(
            database.trashItems,
            TrashItemsCompanion.insert(
              operationId: child,
              mediaId: row.read<String>('id'),
              status: 'unknown',
            ),
          );
          after = row.read<int>('ordinal');
        }
      });
      batches.add(TrashBatch(operationId: child, media: media));
    }
    if (offset != snapshot.media.length) {
      throw const _TrashFailure(Failure.staleRevision);
    }
    _fence(isCurrent);
    await (database.update(
      database.cleaningSessions,
    )..where((t) => t.id.equals(snapshot.sessionId))).write(
      CleaningSessionsCompanion(
        status: const Value('executing'),
        revision: Value(snapshot.revision + 1),
        updatedAt: Value(now),
      ),
    );
    _fence(isCurrent);
    return TrashPlan(operationId: operationId, batches: batches);
  });

  @override
  Future<Result<void>> claim(
    TrashBatch batch, {
    required DecisionGuard isCurrent,
  }) => _transaction(() async {
    _fence(isCurrent);
    final root = _root(batch);
    final parent = await _operation(root);
    final operation = await _operation(batch.operationId);
    if (parent?.state != 'REQUESTED' ||
        operation?.state != 'STAGED' ||
        operation?.sessionId != parent?.sessionId) {
      throw const _TrashFailure(Failure.busy);
    }
    await _checkBatch(batch);
    final blocked = await database
        .customSelect(
          "SELECT 1 FROM trash_operation WHERE (id LIKE ? AND id<? AND state!='SUCCESS') "
          'OR (finished_at IS NULL AND id!=? AND id NOT LIKE ?) LIMIT 1',
          variables: [
            Variable<String>('$root.b%'),
            Variable<String>(batch.operationId),
            Variable<String>(root),
            Variable<String>('$root.b%'),
          ],
        )
        .get();
    if (blocked.isNotEmpty) throw const _TrashFailure(Failure.busy);
    _fence(isCurrent);
    await (database.update(database.trashOperations)
          ..where((t) => t.id.equals(batch.operationId)))
        .write(const TrashOperationsCompanion(state: Value('REQUESTED')));
    _fence(isCurrent);
  });

  @override
  Future<Result<void>> record(TrashBatch batch, TrashResult result) =>
      _transaction(() async {
        final root = _root(batch);
        final parent = await _operation(root);
        final operation = await _operation(batch.operationId);
        if (parent?.state != 'REQUESTED' ||
            operation?.state != 'REQUESTED' ||
            operation?.sessionId != parent?.sessionId) {
          throw const _TrashFailure(Failure.busy);
        }
        final rows = await _checkBatch(batch);
        if (result.operationId != batch.operationId ||
            result.items.length != rows.length ||
            !batch.media.every(result.items.containsKey) ||
            result.items.values.any(
              (o) =>
                  (o.status == TrashItemStatus.success ||
                      o.status == TrashItemStatus.cancelled) &&
                  o.errorCode != null,
            )) {
          throw const _TrashFailure(Failure.eventConflict);
        }
        final now = clock.now().toUtc();
        for (final row in rows) {
          final outcome = result.items[_identity(row)]!;
          await (database.update(database.trashItems)..where(
                (t) =>
                    t.operationId.equals(batch.operationId) &
                    t.mediaId.equals(row.read<String>('id')),
              ))
              .write(
                TrashItemsCompanion(
                  status: Value(outcome.status.name),
                  errorCode: Value(outcome.errorCode?.name),
                  verifiedAt: Value(
                    outcome.status == TrashItemStatus.success ||
                            outcome.status == TrashItemStatus.cancelled
                        ? now
                        : null,
                  ),
                ),
              );
        }
        final values = result.items.values;
        final state = values.any((o) => o.status == TrashItemStatus.unknown)
            ? 'UNKNOWN'
            : values.every((o) => o.status == TrashItemStatus.success)
            ? 'SUCCESS'
            : values.any((o) => o.status == TrashItemStatus.cancelled)
            ? 'CANCELLED'
            : 'FAILED';
        await (database.update(
          database.trashOperations,
        )..where((t) => t.id.equals(batch.operationId))).write(
          TrashOperationsCompanion(
            state: Value(state),
            finishedAt: Value(state == 'UNKNOWN' ? null : now),
          ),
        );
      });

  @override
  Future<Result<TrashExecutionReport>> finish(
    String operationId,
  ) => _transaction(() async {
    if (!_rootPattern.hasMatch(operationId)) {
      throw const _TrashFailure(Failure.eventConflict);
    }
    final parent = await _operation(operationId);
    if (parent == null) throw const _TrashFailure(Failure.invalidSessionState);
    if (parent.state == 'REQUESTED') {
      final now = clock.now().toUtc();
      await database.customUpdate(
        "UPDATE trash_operation SET state='NOT_REQUESTED',finished_at=? WHERE id LIKE ? AND state='STAGED'",
        variables: [
          Variable<int>(now.millisecondsSinceEpoch),
          Variable<String>('$operationId.b%'),
        ],
        updates: {database.trashOperations},
      );
      await database.customUpdate(
        "UPDATE trash_operation SET state='UNKNOWN' WHERE id LIKE ? AND state='REQUESTED'",
        variables: [Variable<String>('$operationId.b%')],
        updates: {database.trashOperations},
      );
      final report = await _report(operationId);
      final recovery = report.status == TrashExecutionStatus.recoveryRequired;
      await (database.update(
        database.trashOperations,
      )..where((t) => t.id.equals(operationId))).write(
        TrashOperationsCompanion(
          state: Value(
            recovery
                ? 'UNKNOWN'
                : report.status == TrashExecutionStatus.completed
                ? 'SUCCESS'
                : 'PARTIAL',
          ),
          finishedAt: Value(recovery ? null : now),
        ),
      );
      final changed = await database.customUpdate(
        'UPDATE cleaning_session SET status=?,updated_at=?,revision=revision+1 '
        "WHERE id=? AND status='executing'",
        variables: [
          Variable<String>(report.status.name),
          Variable<int>(now.millisecondsSinceEpoch),
          Variable<String>(parent.sessionId),
        ],
        updates: {database.cleaningSessions},
      );
      if (changed != 1) throw const _TrashFailure(Failure.invalidSessionState);
      return report;
    }
    return _report(operationId);
  });

  Future<TrashExecutionReport> _report(String root) async {
    final rows = await database
        .customSelect(
          'SELECT o.state,i.status,COUNT(*) AS n FROM trash_operation o '
          'JOIN trash_item i ON i.operation_id=o.id WHERE o.id LIKE ? GROUP BY o.state,i.status',
          variables: [Variable<String>('$root.b%')],
        )
        .get();
    var success = 0, cancelled = 0, failed = 0, unknown = 0, notRequested = 0;
    for (final row in rows) {
      final n = row.read<int>('n');
      if (row.read<String>('state') == 'NOT_REQUESTED') {
        notRequested += n;
        continue;
      }
      switch (row.read<String>('status')) {
        case 'success':
          success += n;
        case 'cancelled':
          cancelled += n;
        case 'failed':
          failed += n;
        default:
          unknown += n;
      }
    }
    if (success + cancelled + failed + unknown + notRequested == 0) {
      throw const _TrashFailure(Failure.eventConflict);
    }
    return TrashExecutionReport(
      operationId: root,
      status: unknown > 0
          ? TrashExecutionStatus.recoveryRequired
          : cancelled + failed + notRequested == 0
          ? TrashExecutionStatus.completed
          : TrashExecutionStatus.partial,
      success: success,
      cancelled: cancelled,
      failed: failed,
      unknown: unknown,
      notRequested: notRequested,
    );
  }

  Future<TrashOperationRow?> _operation(String id) => (database.select(
    database.trashOperations,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<QueryRow>> _checkBatch(TrashBatch batch) async {
    final rows = await database
        .customSelect(
          'SELECT m.id,m.platform,m.native_id,m.volume FROM trash_item i '
          'JOIN media_ref m ON m.id=i.media_id JOIN trash_operation o ON o.id=i.operation_id '
          'JOIN session_item s ON s.media_id=m.id AND s.session_id=o.session_id '
          'WHERE i.operation_id=? ORDER BY s.ordinal',
          variables: [Variable<String>(batch.operationId)],
        )
        .get();
    if (rows.isEmpty ||
        rows.length > batchSize ||
        rows.length != batch.media.length ||
        Iterable<int>.generate(
          rows.length,
        ).any((i) => _identity(rows[i]) != batch.media[i])) {
      throw const _TrashFailure(Failure.eventConflict);
    }
    return rows;
  }

  static String _root(TrashBatch batch) {
    final match = _childPattern.firstMatch(batch.operationId);
    if (match == null) throw const _TrashFailure(Failure.eventConflict);
    return match.group(1)!;
  }

  static MediaId _identity(QueryRow r) => MediaId(
    platform: MediaPlatform.values.byName(r.read<String>('platform')),
    nativeId: r.read<String>('native_id'),
    volume: r.read<String>('volume'),
  );
  static void _fence(DecisionGuard guard) {
    if (!guard()) throw const _TrashFailure(Failure.galleryUnavailable);
  }

  Future<Result<T>> _transaction<T>(Future<T> Function() action) async {
    try {
      return Success(await database.transaction(action));
    } on _TrashFailure catch (e) {
      return Failed(e.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }
}

final class _TrashFailure implements Exception {
  const _TrashFailure(this.failure);
  final Failure failure;
}
