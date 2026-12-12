import '../../../core/result.dart';
import '../../gallery/domain/gallery_permission_gateway.dart';
import '../domain/trash_gateway.dart';
import '../domain/trash_operation_repository.dart';
import '../domain/trash_recovery_repository.dart';
import '../domain/trash_result.dart';
import 'trash_work_lock.dart';

/// Read-only native recovery. No requestTrash, permission request or media
/// resolve/absence inference can be reached through this use case.
final class ReconcileTrash {
  ReconcileTrash({
    required this.repository,
    required this.gateway,
    required this.permissions,
    required this.newNonce,
    TrashWorkLock? workLock,
    this.timeout = const Duration(seconds: 65),
  }) : workLock = workLock ?? TrashWorkLock();
  final TrashRecoveryRepository repository;
  final TrashGateway gateway;
  final GalleryPermissionGateway permissions;
  final String Function() newNonce;
  final TrashWorkLock workLock;
  final Duration timeout;

  Future<Result<TrashRecoveryReport>> call() async {
    final owner = workLock.acquire();
    if (owner == null) return const Failed(Failure.busy);
    try {
      final initial = await repository.inventory();
      if (initial is Failed<TrashRecoveryInventory>) {
        return Failed(initial.failure);
      }
      final inventory = (initial as Success<TrashRecoveryInventory>).value;
      final reports = <String, TrashExecutionReport>{};
      var recovered = 0;
      for (final id in inventory.operationIds) {
        final taken = await repository.take(id, lease: newNonce());
        if (taken is Failed<TrashRecoveryOperation>) {
          return Failed(taken.failure);
        }
        final operation = (taken as Success<TrashRecoveryOperation>).value;
        final results = <String, TrashResult>{};
        for (final pending in operation.batches) {
          final batch = pending.batch;
          var result = _unknown(batch);
          try {
            final permission = await permissions.check().timeout(timeout);
            if (permission is Success<GalleryPermissionAccess> &&
                permission.value.hasAccess &&
                await gateway.capabilities().timeout(timeout) ==
                    TrashCapability.supported) {
              final response = await gateway
                  .reconcile(
                    operationId: batch.operationId,
                    assetIds: batch.media,
                  )
                  .timeout(timeout);
              if (_valid(batch, response)) {
                // Gateway-level failed/unsupported is not historical evidence
                // that an earlier OS request failed. Only verified terminal
                // success/cancel receipts can settle previously unknown items.
                result = TrashResult(
                  operationId: batch.operationId,
                  items: {
                    for (final id in batch.media)
                      id:
                          response.items[id]!.status ==
                                  TrashItemStatus.success ||
                              response.items[id]!.status ==
                                  TrashItemStatus.cancelled
                          ? response.items[id]!
                          : const TrashItemOutcome(
                              TrashItemStatus.unknown,
                              errorCode: TrashErrorCode.unknown,
                            ),
                  },
                );
              }
            }
          } catch (_) {
            /* Uncertainty is preserved; never resend. */
          }
          results[batch.operationId] = result;
        }
        final applied = await repository.apply(operation, results);
        if (applied is Failed<TrashExecutionReport>) {
          return Failed(applied.failure);
        }
        final report = (applied as Success<TrashExecutionReport>).value;
        reports[operation.sessionId] = report;
        if (report.status != TrashExecutionStatus.recoveryRequired) recovered++;
      }
      final after = await repository.inventory();
      if (after is Failed<TrashRecoveryInventory>) return Failed(after.failure);
      final remaining = (after as Success<TrashRecoveryInventory>).value;
      return Success(
        TrashRecoveryReport(
          recovered: recovered,
          pending: remaining.operationIds.length,
          unrecognized: remaining.unrecognized,
          reports: Map.unmodifiable(reports),
        ),
      );
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    } finally {
      workLock.release(owner);
    }
  }

  static bool _valid(TrashBatch batch, TrashResult result) =>
      result.operationId == batch.operationId &&
      result.items.length == batch.media.length &&
      batch.media.every(result.items.containsKey) &&
      result.items.values.every(
        (item) =>
            (item.status != TrashItemStatus.success &&
                item.status != TrashItemStatus.cancelled) ||
            item.errorCode == null,
      );
  static TrashResult _unknown(TrashBatch batch) => TrashResult(
    operationId: batch.operationId,
    items: {
      for (final id in batch.media)
        id: const TrashItemOutcome(
          TrashItemStatus.unknown,
          errorCode: TrashErrorCode.unknown,
        ),
    },
  );
}
