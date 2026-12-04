import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/data/android_trash_probe_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_probe_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];
  Object? payload;
  var nativeFailure = false;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    calls.clear();
    nativeFailure = false;
    payload = {
      'version': 1,
      'status': 'ready',
      'canRequest': true,
      'verified': true,
    };
    messenger.setMockMethodCallHandler(AndroidTrashProbeGateway.channel, (
      call,
    ) async {
      calls.add(call);
      if (nativeFailure) {
        throw PlatformException(code: 'test', message: 'sensitive');
      }
      return payload;
    });
  });
  tearDown(
    () => messenger.setMockMethodCallHandler(
      AndroidTrashProbeGateway.channel,
      null,
    ),
  );

  test('snapshot and reconcile do not submit a trash request', () async {
    const gateway = AndroidTrashProbeGateway();
    expect((await gateway.snapshot()).canRequest, isTrue);
    await gateway.reconcile();
    expect(calls.map((c) => c.method), ['snapshot', 'reconcile']);
  });

  test(
    'no native request without explicit confirmation or valid operation',
    () async {
      const gateway = AndroidTrashProbeGateway();
      await gateway.requestTrash(operationId: 'valid-1', confirmed: false);
      await gateway.requestTrash(operationId: '../path', confirmed: true);
      expect(calls, isEmpty);
    },
  );

  test('confirmed request sends only operation id and confirmation', () async {
    await const AndroidTrashProbeGateway().requestTrash(
      operationId: 'test-1',
      confirmed: true,
    );
    expect(calls.single.method, 'requestTrash');
    expect(calls.single.arguments, {
      'operationId': 'test-1',
      'confirmed': true,
    });
  });

  for (final status in ['success', 'cancelled']) {
    test('$status needs platform verification', () async {
      payload = {
        'version': 1,
        'status': status,
        'canRequest': true,
        'verified': false,
      };
      final value = await const AndroidTrashProbeGateway().snapshot();
      expect(value.status, TrashProbeStatus.unknown);
      expect(value.canRequest, isFalse);
    });
  }

  test('unknown status never permits a new request', () async {
    payload = {
      'version': 1,
      'status': 'unknown',
      'canRequest': true,
      'verified': false,
    };
    final value = await const AndroidTrashProbeGateway().snapshot();
    expect(value.status, TrashProbeStatus.unknown);
    expect(value.canRequest, isFalse);
  });

  test('malformed, future and null payloads stay unknown', () async {
    for (final response in [
      null,
      {'version': 2, 'status': 'success'},
      {'version': 1, 'status': 'future', 'canRequest': true, 'verified': true},
      {'version': 1, 'status': 'ready', 'canRequest': 'yes', 'verified': true},
    ]) {
      payload = response;
      expect(
        (await const AndroidTrashProbeGateway().snapshot()).status,
        TrashProbeStatus.unknown,
      );
    }
  });

  test('native failure stays unknown and is never retried', () async {
    nativeFailure = true;
    final value = await const AndroidTrashProbeGateway().requestTrash(
      operationId: 'test-1',
      confirmed: true,
    );
    expect(value.status, TrashProbeStatus.unknown);
    expect(calls, hasLength(1));
  });

  testWidgets('timeout remains unknown even if native completes later', (
    tester,
  ) async {
    final pending = Completer<Object?>();
    messenger.setMockMethodCallHandler(AndroidTrashProbeGateway.channel, (
      call,
    ) {
      calls.add(call);
      return pending.future;
    });
    final result = const AndroidTrashProbeGateway().requestTrash(
      operationId: 'timeout-1',
      confirmed: true,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 46));
    expect((await result).status, TrashProbeStatus.unknown);
    pending.complete({
      'version': 1,
      'status': 'success',
      'canRequest': false,
      'verified': true,
    });
    await tester.pump();
    expect(calls, hasLength(1));
  });

  test('verified cancelled allows a new explicit request', () async {
    payload = {
      'version': 1,
      'status': 'cancelled',
      'canRequest': true,
      'verified': true,
    };
    final value = await const AndroidTrashProbeGateway().snapshot();
    expect(value.status, TrashProbeStatus.cancelled);
    expect(value.canRequest, isTrue);
  });
}
