import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/data/ios_gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.fluttercandies/photo_manager');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <String>[];
  var nativeState = 0;
  var responseToRequest = 4;
  var pickCount = 0;
  final gateway = IosGalleryPermissionGateway(
    limitedPicker: () async {
      pickCount++;
    },
  );

  setUp(() {
    calls.clear();
    nativeState = 0;
    responseToRequest = 4;
    pickCount = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'log':
          expect(call.arguments, false);
          return null;
        case 'getPermissionState':
        case 'requestPermissionExtend':
          // PHAccessLevel.readWrite is 2 in the pinned plugin's wire format.
          expect((call.arguments as Map)['iosAccessLevel'], 2);
          return call.method == 'getPermissionState'
              ? nativeState
              : responseToRequest;
        case 'openSetting':
          return null;
        default:
          fail('Unexpected platform action: ${call.method}');
      }
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'all iOS permission states remain distinct and checking never prompts',
    () async {
      final states = {
        0: PermissionState.unknown,
        1: PermissionState.restricted,
        2: PermissionState.denied,
        3: PermissionState.authorized,
        4: PermissionState.limited,
      };
      for (final entry in states.entries) {
        calls.clear();
        nativeState = entry.key;
        final result =
            await gateway.check() as Success<GalleryPermissionAccess>;
        expect(result.value.permission, entry.value);
        expect(result.value.canManageSelectedPhotos, entry.key == 4);
        expect(result.value.canOpenSettings, entry.key != 1);
        expect(result.value.hasAccess, entry.key == 3 || entry.key == 4);
        expect(calls, ['log', 'getPermissionState']);
      }
    },
  );

  test(
    'explicit request prompts only if permission has never been decided',
    () async {
      final result =
          await gateway.request() as Success<GalleryPermissionAccess>;
      expect(result.value.permission, PermissionState.limited);
      expect(calls, ['log', 'getPermissionState', 'requestPermissionExtend']);
      for (final state in [1, 2, 3, 4]) {
        calls.clear();
        nativeState = state;
        expect(
          await gateway.request(),
          isA<Success<GalleryPermissionAccess>>(),
        );
        expect(calls, ['log', 'getPermissionState']);
      }
    },
  );

  test(
    'limited picker requires a fresh limited grant and settings never prompts',
    () async {
      nativeState = 4;
      expect(await gateway.manageSelectedPhotos(), isA<Success<void>>());
      nativeState = 2;
      expect(await gateway.manageSelectedPhotos(), isA<Failed<void>>());
      expect(pickCount, 1);
      calls.clear();
      expect(await gateway.openSettings(), isA<Success<void>>());
      expect(calls, ['log', 'openSetting']);
    },
  );

  test('bad native response and platform failure close access', () async {
    nativeState = 99;
    expect(await gateway.check(), isA<Failed<GalleryPermissionAccess>>());
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'synthetic', message: 'private metadata');
    });
    expect(await gateway.check(), isA<Failed<GalleryPermissionAccess>>());
    expect(await gateway.request(), isA<Failed<GalleryPermissionAccess>>());
    expect(await gateway.manageSelectedPhotos(), isA<Failed<void>>());
    expect(await gateway.openSettings(), isA<Failed<void>>());
    expect(pickCount, 0);
  });
}
