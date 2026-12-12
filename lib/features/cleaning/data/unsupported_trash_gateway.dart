import '../../gallery/domain/media_id.dart';
import '../domain/trash_gateway.dart';
import '../domain/trash_result.dart';

/// No native IO. Used while a platform's safe trash behavior is unverified.
final class UnsupportedTrashGateway implements TrashGateway {
  const UnsupportedTrashGateway();

  @override
  Future<TrashCapability> capabilities() async => TrashCapability.unsupported;

  @override
  Future<TrashResult> requestTrash({
    required String operationId,
    required List<MediaId> assetIds,
  }) async => _result(operationId, assetIds, TrashItemStatus.failed);

  @override
  Future<TrashResult> reconcile({
    required String operationId,
    required List<MediaId> assetIds,
  }) async => _result(operationId, assetIds, TrashItemStatus.unknown);

  // A request was not dispatched. Reconciliation cannot establish what happened
  // to an existing operation: unsupported must not turn UNKNOWN into FAILED.
  TrashResult _result(
    String operationId,
    List<MediaId> ids,
    TrashItemStatus status,
  ) => TrashResult(
    operationId: operationId,
    items: {
      for (final id in ids)
        id: TrashItemOutcome(status, errorCode: TrashErrorCode.unsupported),
    },
  );
}
