import 'dart:async';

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
  var validations = 0;
  var saves = 0;
  bool failLoad = false;
  bool failValidation = false;
  Completer<void>? validationWait;
  List<MediaId>? validationIds;
  final prepares = <bool>[];
  final events = <String>[];
  final ids = List.generate(
    100,
    (i) => MediaId(
      platform: MediaPlatform.android,
      nativeId: '${i + 1}',
      volume: 'external_primary',
    ),
  );
  @override
  Future<TrashFixtureCatalog?> load({required bool prepare}) async {
    prepares.add(prepare);
    if (failLoad) throw StateError('Unavailable');
    return TrashFixtureCatalog(ids, operation);
  }

  @override
  Future<TrashFixtureCatalog> validate() async {
    validations++;
    events.add('validate');
    if (validationWait != null) await validationWait!.future;
    if (failValidation) throw StateError('Media unavailable');
    return TrashFixtureCatalog(validationIds ?? ids, operation);
  }

  @override
  Future<void> saveOperation(String operationId) async {
    operation = operationId;
    saves++;
    events.add('save');
  }

  @override
  Future<void> armRecreation(String operationId) async {
    expect(operationId, operation);
    recreations++;
    events.add('arm');
  }
}

class _Gateway implements TrashGateway {
  var requests = 0;
  var reconciliations = 0;
  List<String>? events;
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
    events?.add('request');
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
    gateway.events = fixtures.events;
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
  test(
    'recreation is armed before either request and never called directly',
    () async {
      await probe.load();
      await probe.request(recreate: true);
      expect(fixtures.recreations, 1);
      expect(gateway.requests, 2);
      expect(fixtures.events, [
        'validate',
        'save',
        'arm',
        'request',
        'request',
      ]);
    },
  );
  test('read-only reopen works when original media cannot validate', () async {
    fixtures.operation = 'existing-op';
    fixtures.failValidation = true;
    gateway.status = TrashItemStatus.unknown;
    await probe.load();
    expect(probe.count, 100);
    expect(fixtures.prepares, [false]);
    expect(fixtures.validations, 0);
    expect(await probe.reconcile(), contains('unknown: 100'));
    expect(await probe.request(recreate: true), 'Request blocked.');
    expect(fixtures.saves, 0);
    expect(fixtures.recreations, 0);
    expect(gateway.requests, 0);
    expect(probe.unresolved, isTrue);
  });
  test(
    'new request validates media before saving or arming a native request',
    () async {
      await probe.load();
      fixtures.failValidation = true;
      await expectLater(probe.request(recreate: true), throwsStateError);
      expect(fixtures.validations, 1);
      expect(fixtures.saves, 0);
      expect(fixtures.recreations, 0);
      expect(gateway.requests, 0);
      expect(probe.unresolved, isTrue);
      expect(await probe.request(), 'Request blocked.');
    },
  );
  test('a changed pinned catalog cannot submit the previous refs', () async {
    await probe.load();
    fixtures.validationIds = fixtures.ids.reversed.toList();
    await expectLater(probe.request(), throwsStateError);
    expect(fixtures.saves, 0);
    expect(gateway.requests, 0);
  });
  test('a second request during validation cannot write or launch', () async {
    await probe.load();
    fixtures.validationWait = Completer<void>();
    final first = probe.request();
    expect(await probe.request(), 'Request blocked.');
    await expectLater(probe.load(), throwsStateError);
    expect(fixtures.validations, 1);
    expect(fixtures.saves, 0);
    fixtures.validationWait!.complete();
    await first;
    expect(fixtures.saves, 1);
    expect(gateway.requests, 2);
  });
  test(
    'failed reload cannot leave stale refs enabled for submission',
    () async {
      await probe.load();
      fixtures.failLoad = true;
      await expectLater(probe.load(), throwsStateError);
      expect(probe.count, 0);
      expect(await probe.request(), 'Request blocked.');
      expect(await probe.reconcile(), contains('Load the existing catalog'));
      expect(gateway.requests, 0);
      expect(gateway.reconciliations, 0);
    },
  );
}
