import '../../gallery/domain/media_id.dart';
import 'trash_result.dart';

enum TrashCapability { supported, unsupported }

abstract interface class TrashGateway {
  Future<TrashCapability> capabilities();

  /// Move to the system trash only; never permanently delete or empty trash.
  /// Unsupported/unverified trash behavior must keep the operation disabled.
  /// Call after explicit in-app confirmation. The platform must still
  /// authorize the request. Report unverified items as unknown.
  Future<TrashResult> requestTrash({
    required String operationId,
    required List<MediaId> assetIds,
  });

  /// Recheck the existing operation without submitting another trash request.
  Future<TrashResult> reconcile({
    required String operationId,
    required List<MediaId> assetIds,
  });
}

/// Optional read-only lifecycle gate for platforms that show a system Activity.
/// It must never request permissions, submit trash or reconcile an operation.
abstract interface class TrashConfirmationGate {
  Future<bool> waitUntilReady();
}
