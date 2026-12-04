import '../../gallery/domain/media_id.dart';

enum TrashItemStatus { success, cancelled, failed, unknown }

enum TrashErrorCode {
  permissionDenied,
  unsupported,
  missingAsset,
  busy,
  platformFailure,
  unknown,
}

final class TrashItemOutcome {
  const TrashItemOutcome(this.status, {this.errorCode});

  final TrashItemStatus status;
  final TrashErrorCode? errorCode;
}

final class TrashResult {
  TrashResult({
    required this.operationId,
    required Map<MediaId, TrashItemOutcome> items,
  }) : items = Map.unmodifiable(items);

  final String operationId;
  final Map<MediaId, TrashItemOutcome> items;
}
