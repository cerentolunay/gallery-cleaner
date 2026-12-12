import '../../../core/result.dart';
import '../../gallery/domain/media_id.dart';
import 'decision_repository.dart';
import 'review_repository.dart';
import 'trash_result.dart';

/// One app confirmation owns an aggregate and deterministic native batches.
/// Aggregate IDs are never passed to the native gateway.
final class TrashPlan {
  TrashPlan({required this.operationId, required List<TrashBatch> batches})
    : batches = List.unmodifiable(batches);
  final String operationId;
  final List<TrashBatch> batches;
}

final class TrashBatch {
  TrashBatch({required this.operationId, required List<MediaId> media})
    : media = List.unmodifiable(media);
  final String operationId;
  final List<MediaId> media;
}

enum TrashExecutionStatus { completed, partial, recoveryRequired }

final class TrashExecutionReport {
  const TrashExecutionReport({
    required this.operationId,
    required this.status,
    required this.success,
    required this.cancelled,
    required this.failed,
    required this.unknown,
    required this.notRequested,
  });
  final String operationId;
  final TrashExecutionStatus status;
  final int success, cancelled, failed, unknown, notRequested;
}

abstract interface class TrashOperationRepository {
  /// Atomically fences the revision/candidate set, freezes all batches and
  /// publishes REQUESTED + EXECUTING before any native call is permitted.
  Future<Result<TrashPlan>> begin(
    String operationId,
    ReviewSnapshot snapshot, {
    required DecisionGuard isCurrent,
  });

  /// A one-time claim. REQUESTED/UNKNOWN batches can never be claimed again.
  Future<Result<void>> claim(
    TrashBatch batch, {
    required DecisionGuard isCurrent,
  });
  Future<Result<void>> record(TrashBatch batch, TrashResult result);

  /// Stops unclaimed batches and derives the aggregate/session state. It does
  /// not reconcile or resend any native request.
  Future<Result<TrashExecutionReport>> finish(String operationId);
}
