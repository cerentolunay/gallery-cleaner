import '../../gallery/domain/media_id.dart';
import 'trash_result.dart';

enum TrashCapability { supported, unsupported }

abstract interface class TrashGateway {
  Future<TrashCapability> capabilities();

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
