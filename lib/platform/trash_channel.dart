import 'dart:async';

import 'package:flutter/services.dart';

import '../features/cleaning/domain/trash_gateway.dart';
import '../features/cleaning/domain/trash_result.dart';
import '../features/gallery/domain/media_id.dart';

/// Versioned Android system-trash port. Never retries a mutation.
final class TrashChannel implements TrashGateway, TrashConfirmationGate {
  const TrashChannel({
    this.channel = const MethodChannel('app.gallery/platform.v1'),
    this.timeout = const Duration(seconds: 60),
    this.readinessTimeout = const Duration(seconds: 10),
    this.readinessPollInterval = const Duration(milliseconds: 100),
  });

  final MethodChannel channel;
  final Duration timeout;
  final Duration readinessTimeout, readinessPollInterval;
  static const maxBatchSize = 100;

  static bool validOperation(String value) =>
      RegExp(r'^[A-Za-z0-9][A-Za-z0-9._:-]{0,79}$').stringMatch(value) == value;

  static bool validRef(MediaId id) =>
      id.platform == MediaPlatform.android &&
      RegExp(r'^[1-9][0-9]{0,18}$').stringMatch(id.nativeId) == id.nativeId &&
      BigInt.parse(id.nativeId) <= BigInt.from(9223372036854775807) &&
      (id.volume == 'external' ||
          id.volume == 'external_primary' ||
          RegExp(r'^[0-9a-f]{4}-[0-9a-f]{4}$').stringMatch(id.volume) ==
              id.volume);

  static Map<String, String> encodeRef(MediaId id) => {
    'platform': id.platform.name,
    'nativeId': id.nativeId,
    'volume': id.volume,
  };

  @override
  Future<bool> waitUntilReady() async {
    if (readinessTimeout <= Duration.zero ||
        readinessPollInterval <= Duration.zero) {
      return false;
    }
    final elapsed = Stopwatch()..start();
    try {
      while (elapsed.elapsed < readinessTimeout) {
        final remaining = readinessTimeout - elapsed.elapsed;
        final raw = await channel
            .invokeMethod<Object?>('canPresentTrash', {'version': 1})
            .timeout(remaining);
        if (raw is! Map ||
            raw['version'] is! int ||
            raw['version'] != 1 ||
            raw['ready'] is! bool) {
          return false;
        }
        if (raw['ready'] == true) return true;
        final left = readinessTimeout - elapsed.elapsed;
        if (left <= Duration.zero) return false;
        await Future<void>.delayed(
          left < readinessPollInterval ? left : readinessPollInterval,
        );
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      elapsed.stop();
    }
  }

  @override
  Future<TrashCapability> capabilities() async {
    try {
      final raw = await channel
          .invokeMethod<Object?>('capabilities', {'version': 1})
          .timeout(timeout);
      return raw is Map &&
              raw['version'] is int &&
              raw['version'] == 1 &&
              raw['supported'] == true &&
              raw['maxBatchSize'] == maxBatchSize
          ? TrashCapability.supported
          : TrashCapability.unsupported;
    } catch (_) {
      return TrashCapability.unsupported;
    }
  }

  @override
  Future<TrashResult> requestTrash({
    required String operationId,
    required List<MediaId> assetIds,
  }) => _call('requestTrash', operationId, assetIds);

  @override
  Future<TrashResult> reconcile({
    required String operationId,
    required List<MediaId> assetIds,
  }) => _call('reconcile', operationId, assetIds);

  Future<TrashResult> _call(
    String method,
    String operationId,
    List<MediaId> input,
  ) async {
    // Pin the caller's payload before any await.
    final ids = List<MediaId>.unmodifiable(input);
    TrashResult result(TrashItemStatus status, TrashErrorCode error) =>
        TrashResult(
          operationId: operationId,
          items: {
            for (final id in ids)
              id: TrashItemOutcome(status, errorCode: error),
          },
        );
    if (!validOperation(operationId) ||
        ids.isEmpty ||
        ids.length > maxBatchSize ||
        ids.map((id) => id.nativeId).toSet().length != ids.length ||
        !ids.every(validRef)) {
      return result(TrashItemStatus.failed, TrashErrorCode.platformFailure);
    }
    try {
      final raw = await channel
          .invokeMethod<Object?>(method, {
            'version': 1,
            'operationId': operationId,
            'refs': ids.map(encodeRef).toList(growable: false),
          })
          .timeout(timeout);
      if (raw is! Map ||
          raw['version'] is! int ||
          raw['version'] != 1 ||
          raw['operationId'] != operationId ||
          raw['items'] is! List) {
        return result(TrashItemStatus.unknown, TrashErrorCode.unknown);
      }
      final outcomes = <MediaId, TrashItemOutcome>{};
      for (final item in raw['items'] as List) {
        if (item is! Map || item['ref'] is! Map) {
          return result(TrashItemStatus.unknown, TrashErrorCode.unknown);
        }
        final ref = item['ref'] as Map;
        final id = ids
            .where(
              (id) =>
                  ref['platform'] == id.platform.name &&
                  ref['nativeId'] == id.nativeId &&
                  ref['volume'] == id.volume,
            )
            .firstOrNull;
        final status = TrashItemStatus.values
            .where((s) => s.name == item['status'])
            .firstOrNull;
        final error = TrashErrorCode.values
            .where((e) => e.name == item['error'])
            .firstOrNull;
        if (id == null ||
            outcomes.containsKey(id) ||
            status == null ||
            (item['error'] != null && error == null) ||
            ((status == TrashItemStatus.success ||
                    status == TrashItemStatus.cancelled) &&
                (item['verified'] != true || error != null)) ||
            ((status == TrashItemStatus.failed ||
                    status == TrashItemStatus.unknown) &&
                error == null)) {
          return result(TrashItemStatus.unknown, TrashErrorCode.unknown);
        }
        outcomes[id] = TrashItemOutcome(status, errorCode: error);
      }
      if (outcomes.length != ids.length) {
        return result(TrashItemStatus.unknown, TrashErrorCode.unknown);
      }
      return TrashResult(operationId: operationId, items: outcomes);
    } on MissingPluginException {
      return result(
        method == 'reconcile'
            ? TrashItemStatus.unknown
            : TrashItemStatus.failed,
        TrashErrorCode.unsupported,
      );
    } catch (_) {
      // Transport loss/timeout does not cancel Android's system request.
      return result(TrashItemStatus.unknown, TrashErrorCode.unknown);
    }
  }
}
