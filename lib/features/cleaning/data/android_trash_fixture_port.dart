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
    final ids = (raw['refs'] as List)
        .map((value) {
          final ref = value as Map;
          final id = MediaId(
            platform: MediaPlatform.android,
            nativeId: ref['nativeId'] as String,
            volume: ref['volume'] as String,
          );
          if (!TrashChannel.validRef(id)) {
            throw StateError('Invalid fixture reference');
          }
          return id;
        })
        .toList(growable: false);
    if (ids.length != 100 ||
        ids.map((id) => id.nativeId).toSet().length != 100) {
      throw StateError('Invalid fixture catalog');
    }
    return TrashFixtureCatalog(ids, raw['operationId'] as String?);
  }

  @override
  Future<void> saveOperation(String operationId) => _channel.invokeMethod<void>(
    'saveOperation',
    {'operationId': operationId},
  );
  @override
  Future<void> recreate() => _channel.invokeMethod<void>('recreate');
}
