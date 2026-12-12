import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import '../../../core/result.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../gallery/domain/media_id.dart';
import '../domain/trash_operation_repository.dart';
import '../domain/trash_recovery_repository.dart';
import '../domain/trash_result.dart';

/// Read-only native observations can settle unknown receipts, never resend them.
/// The lease fences a previous process/attempt's late observation at commit time.
final class DriftTrashRecoveryRepository implements TrashRecoveryRepository {
  const DriftTrashRecoveryRepository({
    required this.database,
    required this.clock,
  });

  final AppDatabase database;
  final Clock clock;
  static final _rootPattern = RegExp(r'^t1:[0-9a-f]{32}$');
  static final _leasePattern = RegExp(r'^[0-9a-f]{32}$');
  static final _recoveringPattern = RegExp(r'^RECOVERING:[0-9a-f]{32}$');

  @override
  Future<Result<TrashRecoveryInventory>> inventory() => _transaction(() async {
    final operations = await database.select(database.trashOperations).get();
    final sessions = await (database.select(
      database.cleaningSessions,
    )..where((t) => t.status.isIn(['executing', 'recoveryRequired']))).get();
    final roots = <String>[];
    final covered = <String>{};
    final coveredSessions = <String>{};
    var unrecognized = false;
    final pending = operations.where((row) => row.finishedAt == null).toList()
      ..sort((a, b) {
        final order = a.requestedAt.compareTo(b.requestedAt);
        return order == 0 ? a.id.compareTo(b.id) : order;
      });
    for (final row in pending.where((row) => _rootPattern.hasMatch(row.id))) {
      try {
        final family = await _load(row.id);
        if (!coveredSessions.add(family.parent.sessionId)) {
          unrecognized = true;
          continue;
        }
        roots.add(row.id);
        covered.add(row.id);
        covered.addAll(family.children.map((child) => child.operation.id));
      } on _RecoveryFailure {
        unrecognized = true;
      }
    }
    // A legacy/orphan/unknown state must not disappear merely because it does
    // not match this journal version's aggregate naming convention.
    if (pending.any((row) => !covered.contains(row.id)) ||
        sessions.any((session) => !coveredSessions.contains(session.id)) ||
        operations.any(
          (row) =>
              row.finishedAt != null && !_terminalStates.contains(row.state),
        )) {
      unrecognized = true;
    }
    return TrashRecoveryInventory(
      operationIds: roots,
      unrecognized: unrecognized,
    );
  });

  @override
  Future<Result<TrashRecoveryOperation>> take(
    String operationId, {
    required String lease,
  }) => _transaction(() async {
    if (!_leasePattern.hasMatch(lease)) _corrupt();
    final family = await _load(operationId);
    final now = clock.now().toUtc();
    await (database.update(database.trashOperations)
          ..where((t) => t.id.equals(operationId)))
        .write(TrashOperationsCompanion(state: Value('RECOVERING:$lease')));
    for (final child in family.children) {
      if (child.operation.state == 'STAGED') {
        await (database.update(
          database.trashOperations,
        )..where((t) => t.id.equals(child.operation.id))).write(
          TrashOperationsCompanion(
            state: const Value('NOT_REQUESTED'),
            finishedAt: Value(now),
          ),
        );
      } else if (child.operation.state == 'REQUESTED') {
        await (database.update(database.trashOperations)
              ..where((t) => t.id.equals(child.operation.id)))
            .write(const TrashOperationsCompanion(state: Value('UNKNOWN')));
      }
    }
    final taken = await _load(operationId);
    return TrashRecoveryOperation(
      operationId: operationId,
      sessionId: taken.parent.sessionId,
      lease: lease,
      batches: [
        for (final child in taken.children)
          if (child.operation.state == 'UNKNOWN')
            TrashRecoveryBatch(
              batch: TrashBatch(
                operationId: child.operation.id,
                media: child.items.map((item) => item.identity).toList(),
              ),
              items: {
                for (final item in child.items) item.identity: item.outcome,
              },
            ),
      ],
    );
  });

  @override
  Future<Result<TrashExecutionReport>> apply(
    TrashRecoveryOperation operation,
    Map<String, TrashResult> results,
  ) => _transaction(() async {
    if (!_leasePattern.hasMatch(operation.lease) ||
        !_rootPattern.hasMatch(operation.operationId)) {
      _corrupt();
    }
    final leased = await (database.select(
      database.trashOperations,
    )..where((t) => t.id.equals(operation.operationId))).getSingleOrNull();
    if (leased?.state != 'RECOVERING:${operation.lease}') {
      throw const _RecoveryFailure(Failure.busy);
    }
    final family = await _load(operation.operationId);
    if (family.parent.sessionId != operation.sessionId) _corrupt();
    final unresolved = family.children
        .where((child) => child.operation.state == 'UNKNOWN')
        .toList();
    if (unresolved.length != operation.batches.length ||
        operation.batches.map((b) => b.batch.operationId).toSet().length !=
            unresolved.length) {
      _corrupt();
    }
    for (var index = 0; index < unresolved.length; index++) {
      final child = unresolved[index];
      final snapshot = operation.batches[index];
      if (snapshot.batch.operationId != child.operation.id ||
          snapshot.batch.media.length != child.items.length ||
          snapshot.items.length != child.items.length) {
        _corrupt();
      }
      for (var offset = 0; offset < child.items.length; offset++) {
        final item = child.items[offset];
        final old = snapshot.items[item.identity];
        if (snapshot.batch.media[offset] != item.identity ||
            old == null ||
            old.status != item.outcome.status ||
            old.errorCode != item.outcome.errorCode) {
          _corrupt();
        }
      }
    }
    final ids = unresolved.map((child) => child.operation.id).toSet();
    if (results.keys.any((id) => !ids.contains(id))) _corrupt();
    final now = clock.now().toUtc();
    for (final child in unresolved) {
      final result = results[child.operation.id];
      final valid =
          result != null &&
          result.operationId == child.operation.id &&
          result.items.length == child.items.length &&
          child.items.every((item) => result.items.containsKey(item.identity));
      for (final item in child.items) {
        if (result == null ||
            item.outcome.status != TrashItemStatus.unknown ||
            !valid) {
          continue;
        }
        final observed = result.items[item.identity]!;
        if ((observed.status != TrashItemStatus.success &&
                observed.status != TrashItemStatus.cancelled) ||
            observed.errorCode != null) {
          continue;
        }
        await (database.update(database.trashItems)..where(
              (t) =>
                  t.operationId.equals(child.operation.id) &
                  t.mediaId.equals(item.mediaId),
            ))
            .write(
              TrashItemsCompanion(
                status: Value(observed.status.name),
                errorCode: const Value(null),
                verifiedAt: Value(now),
              ),
            );
      }
    }
    // Re-read item receipts in this same transaction. Unknown observations
    // and unavailable replies never replace previously verified evidence.
    final observed = await _load(
      operation.operationId,
      validateItemState: false,
    );
    var success = 0, cancelled = 0, failed = 0, unknown = 0, notRequested = 0;
    for (final child in observed.children) {
      if (child.operation.state == 'NOT_REQUESTED') {
        notRequested += child.items.length;
        continue;
      }
      final outcomes = child.items.map((item) => item.outcome);
      for (final item in outcomes) {
        switch (item.status) {
          case TrashItemStatus.success:
            success++;
          case TrashItemStatus.cancelled:
            cancelled++;
          case TrashItemStatus.failed:
            failed++;
          case TrashItemStatus.unknown:
            unknown++;
        }
      }
      final state = _state(outcomes);
      await (database.update(
        database.trashOperations,
      )..where((t) => t.id.equals(child.operation.id))).write(
        TrashOperationsCompanion(
          state: Value(state),
          finishedAt: Value(
            state == 'UNKNOWN' ? null : child.operation.finishedAt ?? now,
          ),
        ),
      );
    }
    final status = unknown > 0
        ? TrashExecutionStatus.recoveryRequired
        : cancelled + failed + notRequested == 0
        ? TrashExecutionStatus.completed
        : TrashExecutionStatus.partial;
    await (database.update(
      database.trashOperations,
    )..where((t) => t.id.equals(operation.operationId))).write(
      TrashOperationsCompanion(
        state: Value(
          unknown > 0
              ? 'UNKNOWN'
              : status == TrashExecutionStatus.completed
              ? 'SUCCESS'
              : 'PARTIAL',
        ),
        finishedAt: Value(unknown > 0 ? null : now),
      ),
    );
    final session = await (database.select(
      database.cleaningSessions,
    )..where((t) => t.id.equals(operation.sessionId))).getSingle();
    if (session.status != status.name) {
      await (database.update(
        database.cleaningSessions,
      )..where((t) => t.id.equals(operation.sessionId))).write(
        CleaningSessionsCompanion(
          status: Value(status.name),
          updatedAt: Value(now),
          revision: Value(session.revision + 1),
        ),
      );
    }
    return TrashExecutionReport(
      operationId: operation.operationId,
      status: status,
      success: success,
      cancelled: cancelled,
      failed: failed,
      unknown: unknown,
      notRequested: notRequested,
    );
  });

  static const _terminalStates = {
    'SUCCESS',
    'PARTIAL',
    'CANCELLED',
    'FAILED',
    'NOT_REQUESTED',
  };

  Future<_Family> _load(String root, {bool validateItemState = true}) async {
    if (!_rootPattern.hasMatch(root)) _corrupt();
    final parent = await (database.select(
      database.trashOperations,
    )..where((t) => t.id.equals(root))).getSingleOrNull();
    if (parent == null ||
        parent.finishedAt != null ||
        (parent.state != 'REQUESTED' &&
            parent.state != 'UNKNOWN' &&
            !_recoveringPattern.hasMatch(parent.state))) {
      _corrupt();
    }
    final session = await (database.select(
      database.cleaningSessions,
    )..where((t) => t.id.equals(parent.sessionId))).getSingleOrNull();
    if (session == null ||
        (session.status != 'executing' &&
            session.status != 'recoveryRequired')) {
      _corrupt();
    }
    final rootItems = await (database.select(
      database.trashItems,
    )..where((t) => t.operationId.equals(root))).get();
    if (rootItems.isNotEmpty) _corrupt();
    final foreignFamily = await database
        .customSelect(
          'SELECT 1 FROM trash_operation WHERE session_id=? AND id!=? AND id NOT LIKE ? LIMIT 1',
          variables: [
            Variable<String>(parent.sessionId),
            Variable<String>(root),
            Variable<String>('$root.%'),
          ],
        )
        .get();
    if (foreignFamily.isNotEmpty) _corrupt();
    final operations =
        await (database.select(database.trashOperations)
              ..where((t) => t.id.like('$root.%'))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    if (operations.isEmpty) _corrupt();
    final candidates = await database
        .customSelect(
          "SELECT s.media_id,m.platform,m.native_id,m.volume FROM session_item s JOIN media_ref m ON m.id=s.media_id WHERE s.session_id=? AND s.decision='candidate' ORDER BY s.ordinal",
          variables: [Variable<String>(parent.sessionId)],
        )
        .get();
    final children = <_Child>[];
    final identities = <MediaId>{};
    var offset = 0;
    for (var index = 0; index < operations.length; index++) {
      final row = operations[index];
      if (row.id != '$root.b${index.toRadixString(16).padLeft(8, '0')}' ||
          row.sessionId != parent.sessionId ||
          row.requestedAt != parent.requestedAt ||
          !{
            'STAGED',
            'REQUESTED',
            'UNKNOWN',
            'SUCCESS',
            'CANCELLED',
            'FAILED',
            'NOT_REQUESTED',
          }.contains(row.state) ||
          ((row.finishedAt != null) != _terminalStates.contains(row.state))) {
        _corrupt();
      }
      final receipts = await database
          .customSelect(
            'SELECT i.media_id,i.status,i.error_code,i.verified_at,m.platform,m.native_id,m.volume,s.ordinal '
            'FROM trash_item i LEFT JOIN media_ref m ON m.id=i.media_id '
            'LEFT JOIN session_item s ON s.media_id=i.media_id AND s.session_id=? '
            'WHERE i.operation_id=? ORDER BY s.ordinal',
            variables: [
              Variable<String>(parent.sessionId),
              Variable<String>(row.id),
            ],
          )
          .get();
      if (receipts.isEmpty ||
          receipts.length > 100 ||
          (index + 1 < operations.length && receipts.length != 100)) {
        _corrupt();
      }
      final items = <_Item>[];
      for (final receipt in receipts) {
        if (offset >= candidates.length ||
            receipt.readNullable<int>('ordinal') == null) {
          _corrupt();
        }
        final identity = _identity(receipt);
        if (identity != _identity(candidates[offset]) ||
            receipt.read<String>('media_id') !=
                candidates[offset].read<String>('media_id') ||
            !identities.add(identity)) {
          _corrupt();
        }
        offset++;
        final status = TrashItemStatus.values
            .where((value) => value.name == receipt.read<String>('status'))
            .firstOrNull;
        final errorName = receipt.readNullable<String>('error_code');
        final error = TrashErrorCode.values
            .where((value) => value.name == errorName)
            .firstOrNull;
        final verified = receipt.readNullable<int>('verified_at');
        if (status == null ||
            (errorName != null && error == null) ||
            ((status == TrashItemStatus.success ||
                    status == TrashItemStatus.cancelled) &&
                (error != null || verified == null)) ||
            ((status == TrashItemStatus.unknown ||
                    status == TrashItemStatus.failed) &&
                verified != null)) {
          _corrupt();
        }
        if ((row.state == 'STAGED' ||
                row.state == 'NOT_REQUESTED' ||
                row.state == 'REQUESTED') &&
            (status != TrashItemStatus.unknown ||
                error != null ||
                verified != null)) {
          _corrupt();
        }
        items.add(
          _Item(
            mediaId: receipt.read<String>('media_id'),
            identity: identity,
            outcome: TrashItemOutcome(status, errorCode: error),
          ),
        );
      }
      if (validateItemState &&
          !{'STAGED', 'NOT_REQUESTED', 'REQUESTED'}.contains(row.state) &&
          _state(items.map((item) => item.outcome)) != row.state) {
        _corrupt();
      }
      children.add(_Child(row, items));
    }
    if (offset != candidates.length) _corrupt();
    return _Family(parent, children);
  }

  static String _state(Iterable<TrashItemOutcome> outcomes) =>
      outcomes.any((item) => item.status == TrashItemStatus.unknown)
      ? 'UNKNOWN'
      : outcomes.every((item) => item.status == TrashItemStatus.success)
      ? 'SUCCESS'
      : outcomes.any((item) => item.status == TrashItemStatus.cancelled)
      ? 'CANCELLED'
      : 'FAILED';

  static MediaId _identity(QueryRow row) {
    final platform = MediaPlatform.values
        .where((value) => value.name == row.readNullable<String>('platform'))
        .firstOrNull;
    final nativeId = row.readNullable<String>('native_id');
    final volume = row.readNullable<String>('volume');
    if (platform == null ||
        nativeId == null ||
        nativeId.isEmpty ||
        volume == null) {
      _corrupt();
    }
    return MediaId(platform: platform, nativeId: nativeId, volume: volume);
  }

  static Never _corrupt() =>
      throw const _RecoveryFailure(Failure.eventConflict);

  Future<Result<T>> _transaction<T>(Future<T> Function() action) async {
    try {
      return Success(await database.transaction(action));
    } on _RecoveryFailure catch (error) {
      return Failed(error.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }
}

final class _Family {
  const _Family(this.parent, this.children);
  final TrashOperationRow parent;
  final List<_Child> children;
}

final class _Child {
  const _Child(this.operation, this.items);
  final TrashOperationRow operation;
  final List<_Item> items;
}

final class _Item {
  const _Item({
    required this.mediaId,
    required this.identity,
    required this.outcome,
  });
  final String mediaId;
  final MediaId identity;
  final TrashItemOutcome outcome;
}

final class _RecoveryFailure implements Exception {
  const _RecoveryFailure(this.failure);
  final Failure failure;
}
