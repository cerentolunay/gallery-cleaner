import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/data/unsupported_trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/cleaning/trash_gateway_provider.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/platform/trash_channel.dart';
import 'package:gallery_cleaner/platform/trash_gateway_factory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.gallery/platform.v1');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return {'version': 1, 'supported': true, 'maxBatchSize': 100};
    });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('Android keeps the ENG-19 versioned channel contract', () async {
    final gateway = createTrashGateway(
      platform: TargetPlatform.android,
      isWeb: false,
    );
    expect(gateway, isA<TrashChannel>());
    expect(await gateway.capabilities(), TrashCapability.supported);
    expect(calls.single.method, 'capabilities');
    expect(calls.single.arguments, {'version': 1});
  });
  test(
    'iOS cannot invoke even an installed channel claiming support',
    () async {
      final gateway = createTrashGateway(
        platform: TargetPlatform.iOS,
        isWeb: false,
      );
      const ref = MediaId(
        platform: MediaPlatform.ios,
        nativeId: 'fixture-local/L0/001',
      );
      expect(await gateway.capabilities(), TrashCapability.unsupported);
      expect(
        (await gateway.requestTrash(
          operationId: 'fixture-operation',
          assetIds: [ref],
        )).items[ref]!.errorCode,
        TrashErrorCode.unsupported,
      );
      expect(
        (await gateway.reconcile(
          operationId: 'existing-operation',
          assetIds: [ref],
        )).items[ref]!.status,
        TrashItemStatus.unknown,
      );
      expect(calls, isEmpty);
    },
  );
  for (final platform in TargetPlatform.values) {
    test(
      'web stays unsupported when target platform is ${platform.name}',
      () async {
        final gateway = createTrashGateway(platform: platform, isWeb: true);
        expect(gateway, isA<UnsupportedTrashGateway>());
        expect(await gateway.capabilities(), TrashCapability.unsupported);
        expect(calls, isEmpty);
      },
    );
  }
  for (final platform in [
    TargetPlatform.windows,
    TargetPlatform.linux,
    TargetPlatform.macOS,
    TargetPlatform.fuchsia,
  ]) {
    test('${platform.name} stays unsupported without native calls', () async {
      final gateway = createTrashGateway(platform: platform, isWeb: false);
      expect(await gateway.capabilities(), TrashCapability.unsupported);
      expect(calls, isEmpty);
    });
  }
  test('production Riverpod provider applies iOS safety gate', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      await container.read(trashGatewayProvider).capabilities(),
      TrashCapability.unsupported,
    );
    expect(calls, isEmpty);
  });
  test('production Riverpod provider retains Android bridge', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(trashGatewayProvider), isA<TrashChannel>());
    expect(
      await container.read(trashGatewayProvider).capabilities(),
      TrashCapability.supported,
    );
    expect(calls.single.method, 'capabilities');
  });
}
