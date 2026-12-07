import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/trash_probe_gateway.dart';

final class AndroidTrashProbeGateway implements TrashProbeGateway {
  const AndroidTrashProbeGateway();
  static const channel = MethodChannel('gallery_cleaner/eng06_trash.v1');

  Future<TrashProbeSnapshot> _call(
    String method, [
    Map<String, Object>? args,
  ]) async {
    try {
      final raw = await channel
          .invokeMapMethod<String, Object?>(method, args)
          .timeout(const Duration(seconds: 45));
      if (raw == null ||
          raw['version'] != 1 ||
          raw['status'] is! String ||
          raw['canRequest'] is! bool ||
          raw['verified'] is! bool) {
        return const TrashProbeSnapshot(TrashProbeStatus.unknown);
      }
      final status = TrashProbeStatus.values
          .where((s) => s.name == raw['status'])
          .firstOrNull;
      if (status == null) {
        return const TrashProbeSnapshot(TrashProbeStatus.unknown);
      }
      final verified = raw['verified'] == true;
      if ((status == TrashProbeStatus.success ||
              status == TrashProbeStatus.cancelled) &&
          !verified) {
        return const TrashProbeSnapshot(TrashProbeStatus.unknown);
      }
      return TrashProbeSnapshot(
        status,
        canRequest:
            verified &&
            raw['canRequest'] == true &&
            (status == TrashProbeStatus.ready ||
                status == TrashProbeStatus.cancelled),
        verified: verified,
      );
    } catch (_) {
      // A timeout does not cancel a system request. No automatic retry.
      return const TrashProbeSnapshot(TrashProbeStatus.unknown);
    }
  }

  @override
  Future<TrashProbeSnapshot> snapshot() => _call('snapshot');
  @override
  Future<TrashProbeSnapshot> requestPermission() => _call('requestPermission');
  @override
  Future<TrashProbeSnapshot> reconcile() => _call('reconcile');
  @override
  Future<TrashProbeSnapshot> requestTrash({
    required String operationId,
    required bool confirmed,
  }) {
    if (!confirmed || !RegExp(r'^[A-Za-z0-9-]{1,80}$').hasMatch(operationId)) {
      return Future.value(const TrashProbeSnapshot(TrashProbeStatus.failed));
    }
    return _call('requestTrash', {
      'operationId': operationId,
      'confirmed': true,
    });
  }
}
