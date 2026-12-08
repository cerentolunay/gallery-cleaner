import 'package:photo_manager/photo_manager.dart' as pm;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/data/android_gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.fluttercandies/photo_manager');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  var nativePermission = 2;
  var throwNative = false;
  var pickerCalls = 0;
  final gateway = AndroidGalleryPermissionGateway(
    limitedPicker: ({pm.RequestType type = pm.RequestType.all}) async {
      pickerCalls++;
      expect(type, pm.RequestType.image);
    },
  );

  setUp(() {
    calls.clear();
    nativePermission = 2;
    throwNative = false;
    pickerCalls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (throwNative) {
        throw PlatformException(code: 'synthetic', message: 'private-detail');
      }
      switch (call.method) {
        case 'log':
          expect(call.arguments, false);
          return null;
        case 'getPermissionState':
        case 'requestPermissionExtend':
          final args = call.arguments as Map;
          final android = args['androidPermission'] as Map;
          expect(android['type'], 1);
          expect(android['mediaLocation'], false);
          return nativePermission;
        case 'presentLimited':
          expect((call.arguments as Map)['type'], 1);
          return null;
        case 'openSetting':
          return null;
        default:
          fail('Unexpected platform/media API: ${call.method}');
      }
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  final mappings = {
    0: PermissionState.unknown,
    1: PermissionState.restricted,
    2: PermissionState.denied,
    3: PermissionState.authorized,
    4: PermissionState.limited,
  };
  for (final entry in mappings.entries) {
    test(
      'native ${entry.key} maps to ${entry.value.name}, check never prompts',
      () async {
        nativePermission = entry.key;
        final result = await gateway.check();
        expect(result, isA<Success<GalleryPermissionAccess>>());
        final value = (result as Success<GalleryPermissionAccess>).value;
        expect(value.permission, entry.value);
        expect(
          value.canManageSelectedPhotos,
          entry.value == PermissionState.limited,
        );
        expect(calls.map((c) => c.method), ['log', 'getPermissionState']);
      },
    );
  }

  test(
    'only an explicit request uses requestPermissionExtend, images only',
    () async {
      await gateway.request();
      expect(calls.map((c) => c.method), [
        'log',
        'getPermissionState',
        'requestPermissionExtend',
      ]);
    },
  );

  test('authorized, limited and restricted never re-prompt', () async {
    for (final permission in [1, 3, 4]) {
      calls.clear();
      nativePermission = permission;
      await gateway.request();
      expect(calls.any((c) => c.method == 'requestPermissionExtend'), isFalse);
    }
  });

  test('reselection only works for a current limited grant', () async {
    nativePermission = 4;
    expect(await gateway.manageSelectedPhotos(), isA<Success<void>>());
    expect(calls.map((c) => c.method), ['log', 'getPermissionState']);
    expect(pickerCalls, 1);
    calls.clear();
    nativePermission = 2;
    expect(await gateway.manageSelectedPhotos(), isA<Failed<void>>());
    expect(pickerCalls, 1);
    expect(calls.map((c) => c.method), ['log', 'getPermissionState']);
  });

  test('app settings is explicit and never requests a grant', () async {
    expect(await gateway.openSettings(), isA<Success<void>>());
    expect(calls.map((c) => c.method), ['log', 'openSetting']);
  });

  test('native exceptions and unknown enum indices are sanitized', () async {
    throwNative = true;
    expect(await gateway.check(), isA<Failed<GalleryPermissionAccess>>());
    expect(await gateway.request(), isA<Failed<GalleryPermissionAccess>>());
    expect(await gateway.openSettings(), isA<Failed<void>>());
    expect(await gateway.manageSelectedPhotos(), isA<Failed<void>>());
    throwNative = false;
    nativePermission = 99;
    expect(await gateway.check(), isA<Failed<GalleryPermissionAccess>>());
  });

  test('iOS composition stays unsupported and calls no native API', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final port = container.read(galleryPermissionGatewayProvider);
    final result = await port.check() as Success<GalleryPermissionAccess>;
    expect(result.value.supported, isFalse);
    expect(result.value.hasAccess, isFalse);
    expect(calls, isEmpty);
  });
}
