import '../../gallery/domain/media_id.dart';

/// Debug harness only; product execution never depends on this port.
final class TrashFixtureCatalog {
  TrashFixtureCatalog(List<MediaId> ids, this.operationId)
    : ids = List.unmodifiable(ids);
  final List<MediaId> ids;
  final String? operationId;
}

abstract interface class TrashFixturePort {
  Future<TrashFixtureCatalog?> load({required bool prepare});
  Future<TrashFixtureCatalog> validate();
  Future<void> saveOperation(String operationId);
  Future<void> armRecreation(String operationId);
}
