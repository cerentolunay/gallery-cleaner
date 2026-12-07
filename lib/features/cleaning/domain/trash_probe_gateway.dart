enum TrashProbeStatus {
  ready,
  cancelled,
  success,
  unknown,
  permissionDenied,
  missingFixture,
  alreadyTrashed,
  unsupported,
  failed,
}

final class TrashProbeSnapshot {
  const TrashProbeSnapshot(
    this.status, {
    this.canRequest = false,
    this.verified = false,
  });
  final TrashProbeStatus status;
  final bool canRequest;
  final bool verified;
}

/// ENG-06 debug-only port. The platform selects the single synthetic fixture.
abstract interface class TrashProbeGateway {
  Future<TrashProbeSnapshot> snapshot();
  Future<TrashProbeSnapshot> requestPermission();
  Future<TrashProbeSnapshot> requestTrash({
    required String operationId,
    required bool confirmed,
  });
  Future<TrashProbeSnapshot> reconcile();
}
