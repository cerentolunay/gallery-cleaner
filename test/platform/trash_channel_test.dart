import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/platform/trash_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.gallery/platform.v1');
  const gateway = TrashChannel();
  const id = MediaId(
    platform: MediaPlatform.android,
    nativeId: '7',
    volume: 'external',
  );
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  Object? payload;
  Object? failure;
  Map<String, Object?> item({
    MediaId ref = id,
    String status = 'success',
    Object? error,
    bool verified = true,
  }) => {
    'ref': TrashChannel.encodeRef(ref),
    'status': status,
    'error': error,
    'verified': verified,
  };
  Map<String, Object?> response(List<Object?> items) => {
    'version': 1,
    'operationId': 'op-1',
    'items': items,
  };
  setUp(() {
    calls.clear();
    failure = null;
    payload = response([item()]);
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (failure != null) throw failure!;
      return payload;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));
  Future<TrashResult> request([List<MediaId> ids = const [id]]) =>
      gateway.requestTrash(operationId: 'op-1', assetIds: ids);

  test('versioned capability fails closed', () async {
    for (final value in [
      null,
      {'version': 2, 'supported': true, 'maxBatchSize': 100},
      {'version': 1, 'supported': true, 'maxBatchSize': 200},
      {'version': 1, 'supported': false, 'maxBatchSize': 100},
    ]) {
      payload = value;
      expect(await gateway.capabilities(), TrashCapability.unsupported);
    }
    payload = {'version': 1, 'supported': true, 'maxBatchSize': 100};
    expect(await gateway.capabilities(), TrashCapability.supported);
  });
  test('request and reconcile carry pinned typed refs and version', () async {
    expect((await request()).items[id]!.status, TrashItemStatus.success);
    await gateway.reconcile(operationId: 'op-1', assetIds: [id]);
    expect(calls.map((c) => c.method), ['requestTrash', 'reconcile']);
    expect(calls.first.arguments, {
      'version': 1,
      'operationId': 'op-1',
      'refs': [TrashChannel.encodeRef(id)],
    });
  });
  test('invalid operations never cross the channel', () async {
    for (final op in ['', '../op', 'a' * 81, 'op/path']) {
      await gateway.requestTrash(operationId: op, assetIds: [id]);
    }
    expect(calls, isEmpty);
  });
  test(
    'empty duplicate overflowing and foreign refs never cross channel',
    () async {
      final invalid = <List<MediaId>>[
        [],
        [id, id],
        List.generate(
          101,
          (i) => MediaId(
            platform: MediaPlatform.android,
            nativeId: '${i + 1}',
            volume: 'external',
          ),
        ),
        [const MediaId(platform: MediaPlatform.ios, nativeId: '7')],
        for (final native in ['0', '01', '-1', '7/path', '9223372036854775808'])
          [
            MediaId(
              platform: MediaPlatform.android,
              nativeId: native,
              volume: 'external',
            ),
          ],
        for (final volume in ['', '../external', 'internal', 'content://media'])
          [
            MediaId(
              platform: MediaPlatform.android,
              nativeId: '7',
              volume: volume,
            ),
          ],
      ];
      for (final ids in invalid) {
        await request(ids);
      }
      expect(calls, isEmpty);
    },
  );
  for (final status in ['success', 'cancelled']) {
    test('$status requires verification and no error', () async {
      for (final value in [
        item(status: status, verified: false),
        item(status: status, error: 'unknown'),
      ]) {
        payload = response([value]);
        expect((await request()).items[id]!.status, TrashItemStatus.unknown);
      }
      payload = response([item(status: status)]);
      expect((await request()).items[id]!.status.name, status);
    });
  }
  for (final code in TrashErrorCode.values) {
    test('typed error ${code.name} survives without raw text', () async {
      payload = response([
        item(status: 'failed', error: code.name, verified: false),
      ]);
      expect((await request()).items[id]!.errorCode, code);
    });
  }
  test('malformed or mismatched envelopes fail closed', () async {
    for (final value in [
      null,
      [],
      {
        'version': 2,
        'operationId': 'op-1',
        'items': [item()],
      },
      {
        'version': 1,
        'operationId': 'other',
        'items': [item()],
      },
      response([]),
      response([item(), item()]),
      response([{}]),
      response([
        item(
          ref: const MediaId(
            platform: MediaPlatform.android,
            nativeId: '8',
            volume: 'external',
          ),
        ),
      ]),
      response([item(status: 'new-status')]),
      response([item(status: 'failed', error: 'sensitive raw exception')]),
      response([item(status: 'unknown', error: null)]),
    ]) {
      payload = value;
      expect((await request()).items[id]!.status, TrashItemStatus.unknown);
    }
  });
  test('missing plugin is unsupported; transport failure is unknown', () async {
    failure = MissingPluginException();
    expect((await request()).items[id]!.errorCode, TrashErrorCode.unsupported);
    failure = PlatformException(
      code: 'error',
      message: 'sensitive raw exception',
    );
    expect((await request()).items[id]!.errorCode, TrashErrorCode.unknown);
  });
  test(
    'timeout never resubmits and late reply does not replace result',
    () async {
      final reply = Completer<Object?>();
      messenger.setMockMethodCallHandler(channel, (call) {
        calls.add(call);
        return reply.future;
      });
      final result = await const TrashChannel(
        timeout: Duration(milliseconds: 10),
      ).requestTrash(operationId: 'op-1', assetIds: [id]);
      expect(result.items[id]!.status, TrashItemStatus.unknown);
      reply.complete(response([item()]));
      await Future<void>.delayed(Duration.zero);
      expect(calls.length, 1);
      expect(result.items[id]!.status, TrashItemStatus.unknown);
    },
  );
  test('input and result collections are immutable snapshots', () async {
    final input = [id];
    final future = request(input);
    input.clear();
    final result = await future;
    expect((calls.single.arguments as Map)['refs'], hasLength(1));
    expect(() => result.items.clear(), throwsUnsupportedError);
  });
  test('wire version must be an integer rather than a numeric alias', () async {
    payload = {'version': 1.0, 'supported': true, 'maxBatchSize': 100};
    expect(await gateway.capabilities(), TrashCapability.unsupported);
    payload = {
      ...response([item()]),
      'version': 1.0,
    };
    expect((await request()).items[id]!.status, TrashItemStatus.unknown);
  });
  test(
    'operation and media references reject trailing control characters',
    () async {
      for (final suffix in ['\n', '\r', '\r\n']) {
        expect(TrashChannel.validOperation('op-1$suffix'), isFalse);
        expect(
          TrashChannel.validRef(
            MediaId(
              platform: MediaPlatform.android,
              nativeId: '7$suffix',
              volume: 'external',
            ),
          ),
          isFalse,
        );
        expect(
          TrashChannel.validRef(
            MediaId(
              platform: MediaPlatform.android,
              nativeId: '7',
              volume: 'ab12-34cd$suffix',
            ),
          ),
          isFalse,
        );
      }
      expect(calls, isEmpty);
    },
  );
  test(
    'missing plugin during reconcile cannot resolve a pending operation',
    () async {
      failure = MissingPluginException();
      final value = await gateway.reconcile(
        operationId: 'op-1',
        assetIds: [id],
      );
      expect(value.items[id]!.status, TrashItemStatus.unknown);
      expect(value.items[id]!.errorCode, TrashErrorCode.unsupported);
      expect(calls.single.method, 'reconcile');
    },
  );
  test(
    'readiness waits by reading state only, never resubmitting trash',
    () async {
      var polls = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return {'version': 1, 'ready': ++polls >= 2};
      });
      expect(
        await const TrashChannel(
          readinessTimeout: Duration(seconds: 1),
          readinessPollInterval: Duration(milliseconds: 1),
        ).waitUntilReady(),
        isTrue,
      );
      expect(calls.length, 2);
      expect(
        calls.every(
          (c) =>
              c.method == 'canPresentTrash' &&
              (c.arguments as Map).length == 1 &&
              (c.arguments as Map)['version'] == 1,
        ),
        isTrue,
      );
    },
  );
  test(
    'invalid readiness envelopes stop without a mutation or retry',
    () async {
      for (final raw in [
        null,
        [],
        {'version': 1.0, 'ready': true},
        {'version': 2, 'ready': true},
        {'version': 1, 'ready': 'true'},
        {'version': 1},
      ]) {
        calls.clear();
        payload = raw;
        expect(await gateway.waitUntilReady(), isFalse);
        expect(calls.length, 1);
        expect(calls.single.method, 'canPresentTrash');
      }
    },
  );
  test('missing readiness method stops without any trash request', () async {
    failure = MissingPluginException();
    expect(await gateway.waitUntilReady(), isFalse);
    expect(calls.single.method, 'canPresentTrash');
  });
  test(
    'hanging readiness response has a bounded deadline and ignores late state',
    () async {
      final reply = Completer<Object?>();
      messenger.setMockMethodCallHandler(channel, (call) {
        calls.add(call);
        return reply.future;
      });
      expect(
        await const TrashChannel(
          readinessTimeout: Duration(milliseconds: 10),
        ).waitUntilReady(),
        isFalse,
      );
      reply.complete({'version': 1, 'ready': true});
      await Future<void>.delayed(Duration.zero);
      expect(calls.length, 1);
      expect(calls.single.method, 'canPresentTrash');
    },
  );
  test('invalid readiness timing never crosses the channel', () async {
    expect(
      await const TrashChannel(
        readinessTimeout: Duration.zero,
      ).waitUntilReady(),
      isFalse,
    );
    expect(
      await const TrashChannel(
        readinessPollInterval: Duration.zero,
      ).waitUntilReady(),
      isFalse,
    );
    expect(calls, isEmpty);
  });
}
