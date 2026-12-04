import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/android_trash_probe_gateway.dart';
import 'domain/trash_probe_gateway.dart';

final trashProbeGatewayProvider = Provider<TrashProbeGateway>((ref) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return const _UnsupportedGateway();
  }
  return const AndroidTrashProbeGateway();
});

final class _UnsupportedGateway implements TrashProbeGateway {
  const _UnsupportedGateway();
  static const value = TrashProbeSnapshot(TrashProbeStatus.unsupported);
  @override
  Future<TrashProbeSnapshot> snapshot() async => value;
  @override
  Future<TrashProbeSnapshot> requestPermission() async => value;
  @override
  Future<TrashProbeSnapshot> reconcile() async => value;
  @override
  Future<TrashProbeSnapshot> requestTrash({
    required String operationId,
    required bool confirmed,
  }) async => value;
}
