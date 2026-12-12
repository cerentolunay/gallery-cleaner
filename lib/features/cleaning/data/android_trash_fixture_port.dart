import 'package:flutter/services.dart';

import '../../../platform/trash_channel.dart';
import '../../gallery/domain/media_id.dart';
import '../domain/trash_fixture_port.dart';

final class AndroidTrashFixturePort implements TrashFixturePort {
  const AndroidTrashFixturePort();
  static const _channel = MethodChannel('gallery_cleaner/eng19_fixtures.v1');
  @override
  Future<TrashFixtureCatalog?> load({required bool prepare}) async {
    final raw = await _channel.invokeMapMethod<String, Object?>(
      prepare ? 'prepare' : 'catalog',
    );
    if (raw == null) return null;
    return _catalog(raw);
  }

  TrashFixtureCatalog _catalog(Map<String, Object?> raw) {
    final ids = (raw['refs'] as List)
        .map((value) {
          final ref = value as Map;
          final id = MediaId(
            platform: MediaPlatform.android,
            nativeId: ref['nativeId'] as String,
            volume: ref['volume'] as String,
          );
          if (ref['platform'] != 'android' ||
              id.volume != 'external_primary' ||
              !TrashChannel.validRef(id)) {
            throw StateError('Invalid fixture reference');
          }
          return id;
        })
        .toList(growable: false);
    if (ids.length != 100 ||
        ids.map((id) => id.nativeId).toSet().length != 100) {
      throw StateError('Invalid fixture catalog');
    }
    final operation = raw['operationId'] as String?;
    if (operation != null && !TrashChannel.validOperation(operation)) {
      throw StateError('Invalid fixture operation');
    }
    return TrashFixtureCatalog(ids, operation);
  }

  @override
  Future<TrashFixtureCatalog> validate() async {
    final raw = await _channel.invokeMapMethod<String, Object?>('validate');
    if (raw == null) throw StateError('Fixture validation unavailable');
    return _catalog(raw);
  }

  @override
  Future<void> saveOperation(String operationId) => _channel.invokeMethod<void>(
    'saveOperation',
    {'operationId': operationId},
  );
  @override
  Future<void> armRecreation(String operationId) => _channel.invokeMethod<void>(
    'armRecreation',
    {'operationId': operationId},
  );
}
