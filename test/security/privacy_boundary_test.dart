import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/gallery/data/android_gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/data/device_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/platform/trash_channel.dart';

// These are invented diagnostic canaries, never personal media or a real DB.
const _mediaCanary = 'ENG27_SYNTHETIC_MEDIA_ID_CANARY';
const _pathCanary = '/synthetic/eng27-path-canary.png';
const _databaseCanary = 'ENG27_SYNTHETIC_DATABASE_ROW_CANARY';
const _stackCanary = 'ENG27_SYNTHETIC_NATIVE_STACK_CANARY';
const _canaries = [_mediaCanary, _pathCanary, _databaseCanary, _stackCanary];

ByteData _nativeFailureEnvelope() {
  // The normal mock method handler discards PlatformException.stacktrace.
  // Use the standard wire error envelope to exercise all native error fields.
  const codec = StandardMessageCodec();
  final buffer = WriteBuffer()..putUint8(1);
  codec.writeValue(buffer, 'syntheticFailure');
  codec.writeValue(buffer, _mediaCanary);
  codec.writeValue(buffer, {
    'path': _pathCanary,
    'databaseRow': _databaseCanary,
  });
  codec.writeValue(buffer, _stackCanary);
  return buffer.done();
}

Future<void> _expectNoDiagnosticLeak(Future<void> Function() action) async {
  final observed = <String>[];
  final previousDebugPrint = debugPrint;
  final previousFlutterError = FlutterError.onError;
  debugPrint = (message, {wrapWidth}) {
    if (message != null) observed.add(message);
    previousDebugPrint(message, wrapWidth: wrapWidth);
  };
  FlutterError.onError = (details) {
    observed.add(details.toString());
    // Observing diagnostics must never consume a framework error or test failure.
    if (previousFlutterError != null) {
      previousFlutterError(details);
    } else {
      FlutterError.presentError(details);
    }
  };
  try {
    await runZoned(
      action,
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) {
          observed.add(line);
          parent.print(zone, line);
        },
      ),
    );
  } finally {
    debugPrint = previousDebugPrint;
    FlutterError.onError = previousFlutterError;
  }
  for (final canary in _canaries) {
    expect(
      observed.any((line) => line.contains(canary)),
      isFalse,
      reason: 'Native exception details must not reach diagnostic output',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const galleryChannel = MethodChannel('com.fluttercandies/photo_manager');
  const trashChannel = MethodChannel('app.gallery/platform.v1');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMessageHandler(galleryChannel.name, null);
    messenger.setMockMessageHandler(trashChannel.name, null);
  });

  test(
    'permission request sanitizes native diagnostics without logging',
    () async {
      final methods = <String>[];
      messenger.setMockMessageHandler(galleryChannel.name, (message) async {
        final call = galleryChannel.codec.decodeMethodCall(message);
        methods.add(call.method);
        switch (call.method) {
          case 'log':
            expect(call.arguments, isFalse);
            return galleryChannel.codec.encodeSuccessEnvelope(null);
          case 'getPermissionState':
            return galleryChannel.codec.encodeSuccessEnvelope(2); // Denied.
          case 'requestPermissionExtend':
            return _nativeFailureEnvelope();
          default:
            fail('Unexpected native call in isolated permission test');
        }
      });

      await _expectNoDiagnosticLeak(() async {
        final result = await AndroidGalleryPermissionGateway().request();
        expect(result, isA<Failed<GalleryPermissionAccess>>());
        expect((result as Failed).failure, Failure.galleryUnavailable);
      });
      expect(methods, ['log', 'getPermissionState', 'requestPermissionExtend']);
    },
  );

  test('gallery query sanitizes native diagnostics without logging', () async {
    final methods = <String>[];
    messenger.setMockMessageHandler(galleryChannel.name, (message) async {
      final call = galleryChannel.codec.decodeMethodCall(message);
      methods.add(call.method);
      switch (call.method) {
        case 'log':
          expect(call.arguments, isFalse);
          return galleryChannel.codec.encodeSuccessEnvelope(null);
        case 'getPermissionState':
          return galleryChannel.codec.encodeSuccessEnvelope(3); // Authorized.
        case 'systemVersion':
          return galleryChannel.codec.encodeSuccessEnvelope('36');
        case 'getAssetPathList':
          return _nativeFailureEnvelope();
        default:
          fail('Unexpected native call in isolated gallery test');
      }
    });
    final repository = DeviceGalleryRepository(
      permissions: AndroidGalleryPermissionGateway(),
      isCurrent: () => true,
    );

    await _expectNoDiagnosticLeak(() async {
      final result = await repository.listAlbums();
      expect(result, isA<Failed<List<GalleryAlbum>>>());
      expect((result as Failed).failure, Failure.galleryUnavailable);
    });
    expect(methods, [
      'log',
      'getPermissionState',
      'systemVersion',
      'getAssetPathList',
    ]);
  });

  for (final method in ['requestTrash', 'reconcile']) {
    test(
      '$method keeps native diagnostics private and never retries',
      () async {
        final methods = <String>[];
        messenger.setMockMessageHandler(trashChannel.name, (message) async {
          methods.add(trashChannel.codec.decodeMethodCall(message).method);
          return _nativeFailureEnvelope();
        });
        const gateway = TrashChannel();
        const media = MediaId(
          platform: MediaPlatform.android,
          nativeId: '900001',
          volume: 'external',
        );

        await _expectNoDiagnosticLeak(() async {
          final result = await (method == 'requestTrash'
              ? gateway.requestTrash(
                  operationId: 'eng27-privacy-fixture',
                  assetIds: [media],
                )
              : gateway.reconcile(
                  operationId: 'eng27-privacy-fixture',
                  assetIds: [media],
                ));
          expect(result.operationId, 'eng27-privacy-fixture');
          expect(result.items.keys, [media]);
          expect(result.items[media]!.status, TrashItemStatus.unknown);
          expect(result.items[media]!.errorCode, TrashErrorCode.unknown);
          await Future<void>.delayed(Duration.zero);
        });
        expect(methods, [method]);
      },
    );
  }

  test('main manifest omits network and broad media management permissions', () {
    // Source policy only: this does not validate the release merged manifest,
    // runtime network traffic, OS backup, or the absence of deletion fallbacks.
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync().replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
    final permissions = RegExp(
      r'<uses-permission(?:-sdk-\d+)?\b[^>]*\bandroid:name\s*=\s*"([^"]+)"',
    ).allMatches(manifest).map((match) => match.group(1)!).toSet();
    for (final permission in [
      'android.permission.INTERNET',
      'android.permission.MANAGE_EXTERNAL_STORAGE',
      'android.permission.WRITE_EXTERNAL_STORAGE',
      'android.permission.MANAGE_MEDIA',
    ]) {
      expect(permissions, isNot(contains(permission)));
    }
  });
}
