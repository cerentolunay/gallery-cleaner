import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/application/android_trash_bridge_probe.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_fixture_port.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';

import '../gallery/support/fake_gallery_permission_gateway.dart';

class _Fixtures implements TrashFixturePort {
  String? operation;
  var recreations = 0;
  final ids = List.generate(
    100,
    (i) => MediaId(
      platform: MediaPlatform.android,
      nativeId: '${i + 1}',
      volume: 'external_primary',
    ),
  );
  @override
  Future<TrashFixtureCatalog?> load({required bool prepare}) async =>
      TrashFixtureCatalog(ids, operation);
  @override
  Future<void> saveOperation(String operationId) async {
    operation = operationId;
  }

  @override
  Future<void> recreate() async {
    recreations++;
  }
}

class _Gateway implements TrashGateway {
  var requests = 0;
  var reconciliations = 0;
  TrashItemStatus status = TrashItemStatus.cancelled;
  TrashResult response(String op, List<MediaId> ids, {bool busy = false}) =>
      TrashResult(
        operationId: op,
        items: {
          for (final id in ids)
            id: TrashItemOutcome(
              busy ? TrashItemStatus.failed : status,
              errorCode: busy
                  ? TrashErrorCode.busy
                  : status == TrashItemStatus.unknown
                  ? TrashErrorCode.unknown
                  : null,
            ),
        },
      );
  @override
  Future<TrashCapability> capabilities() async => TrashCapability.supported;
  @override
  Future<TrashResult> requestTrash({
    required String operationId,
    required List<MediaId> assetIds,
  }) async {
    requests++;
    return response(operationId, assetIds, busy: operationId.endsWith('-busy'));
  }

  @override
  Future<TrashResult> reconcile({
    required String operationId,
    required List<MediaId> assetIds,
  }) async {
    reconciliations++;
    return response(operationId, assetIds);
  }
}

void main() {
  late _Fixtures fixtures;
  late _Gateway gateway;
  late AndroidTrashBridgeProbe probe;
  setUp(() {
    fixtures = _Fixtures();
    gateway = _Gateway();
    probe = AndroidTrashBridgeProbe(
      gateway: gateway,
      fixtures: fixtures,
      permissions: FakeGalleryPermissionGateway(),
    );
  });
  test('loading catalog and permission never submit mutation', () async {
    await probe.load(prepare: true);
    await probe.permission();
    expect(probe.count, 100);
    expect(gateway.requests, 0);
  });
  test('only explicit request submits one operation plus busy probe', () async {
    expect(await probe.request(), 'Request blocked.');
    await probe.load();
    final value = await probe.request();
    expect(value, contains('cancelled: 100'));
    expect(value, contains('Concurrent request: busy'));
    expect(gateway.requests, 2);
    expect(fixtures.operation, isNotNull);
    expect(probe.unresolved, isFalse);
  });
  test('unknown cannot be resubmitted and reconcile is read only', () async {
    gateway.status = TrashItemStatus.unknown;
    await probe.load();
    await probe.request();
    expect(probe.unresolved, isTrue);
    await probe.request();
    await probe.reconcile();
    expect(gateway.requests, 2);
    expect(gateway.reconciliations, 1);
  });
  test(
    'reopened catalog requires explicit reconciliation before another request',
    () async {
      fixtures.operation = 'existing-op';
      await probe.load();
      await probe.request();
      expect(gateway.requests, 0);
      expect(await probe.reconcile(), contains('cancelled: 100'));
      expect(probe.unresolved, isFalse);
    },
  );
  test('verified completion disables further submissions', () async {
    gateway.status = TrashItemStatus.success;
    await probe.load();
    await probe.request();
    await probe.request();
    expect(probe.completed, isTrue);
    expect(gateway.requests, 2);
  });
  test('activity recreation is opt in and does not retry', () async {
    await probe.load();
    await probe.request(recreate: true);
    expect(fixtures.recreations, 1);
    expect(gateway.requests, 2);
  });
}
