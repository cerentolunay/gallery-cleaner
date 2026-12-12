import '../../../core/result.dart';
import '../../gallery/domain/media_id.dart';
import 'trash_operation_repository.dart';
import 'trash_result.dart';

final class TrashRecoveryInventory {
  TrashRecoveryInventory({
    required List<String> operationIds,
    this.unrecognized = false,
  }) : operationIds = List.unmodifiable(operationIds);
  final List<String> operationIds;
  final bool unrecognized;
  bool get blocked => unrecognized || operationIds.isNotEmpty;
}

final class TrashRecoveryBatch {
  TrashRecoveryBatch({
    required this.batch,
    required Map<MediaId, TrashItemOutcome> items,
  }) : items = Map.unmodifiable(items);
  final TrashBatch batch;
  final Map<MediaId, TrashItemOutcome> items;
}

final class TrashRecoveryOperation {
  TrashRecoveryOperation({
    required this.operationId,
    required this.sessionId,
    required this.lease,
    required List<TrashRecoveryBatch> batches,
  }) : batches = List.unmodifiable(batches);
  final String operationId, sessionId, lease;

  /// Only REQUESTED/UNKNOWN batches; no staged or terminal batch is sent native.
  final List<TrashRecoveryBatch> batches;
}

final class TrashRecoveryReport {
  const TrashRecoveryReport({
    required this.recovered,
    required this.pending,
    required this.unrecognized,
    this.reports = const {},
  });
  final int recovered, pending;
  final bool unrecognized;
  final Map<String, TrashExecutionReport> reports;
  bool get blocked => pending > 0 || unrecognized;
}

abstract interface class TrashRecoveryRepository {
  Future<Result<TrashRecoveryInventory>> inventory();

  /// Freeze remaining STAGED batches as NOT_REQUESTED and persist an opaque
  /// recovery lease. Existing receipts and immutable identities stay intact.
  Future<Result<TrashRecoveryOperation>> take(
    String operationId, {
    required String lease,
  });

  /// Fence the lease; only unknown items can gain verified success/cancelled.
  /// Failed/unsupported/missing/permission evidence cannot settle uncertainty.
  /// Recompute the aggregate/session atomically, including crash-before-finish.
  Future<Result<TrashExecutionReport>> apply(
    TrashRecoveryOperation operation,
    Map<String, TrashResult> results,
  );
}
