import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/data/photo_manager_gallery_probe_source.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_probe_source.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.fluttercandies/photo_manager');
  final calls = <MethodCall>[];
  var permission = 3;
  var revokeOnRecheck = false;
  var permissionChecks = 0;
  var fail = false;
  var empty = false;
  var nullThumbnail = false;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    calls.clear();
    permission = 3;
    permissionChecks = 0;
    revokeOnRecheck = false;
    fail = false;
    empty = false;
    nullThumbnail = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (fail) {
        throw PlatformException(
          code: 'test',
          message: 'sensitive-native-detail',
        );
      }
      switch (call.method) {
        case 'log':
          expect(call.arguments, false);
          return null;
        case 'getPermissionState':
          permissionChecks++;
          return revokeOnRecheck && permissionChecks > 1 ? 2 : permission;
        case 'requestPermissionExtend':
          final args = Map<String, dynamic>.from(call.arguments as Map);
          final android = args['androidPermission'] as Map;
          expect(android['type'], 1); // Images only.
          expect(android['mediaLocation'], false);
          return permission;
        case 'getAssetPathList':
          final args = call.arguments as Map;
          expect(args['type'], 1);
          expect(args['hasAll'], false);
          return {
            'data': [
              {'id': 'other', 'name': 'Other album', 'isAll': false},
              if (!empty)
                {
                  'id': 'fixture-album',
                  'name': PhotoManagerGalleryProbeSource.fixtureAlbum,
                  'isAll': false,
                },
            ],
          };
        case 'getAssetListPaged':
          final args = call.arguments as Map;
          expect(args['id'], 'fixture-album');
          expect(args['size'], 50);
          return {
            'data': [
              {
                'id': 'not-fixture',
                'type': 1,
                'title': 'other.png',
                'width': 64,
                'height': 64,
              },
              {
                'id': 'video',
                'type': 2,
                'title': 'eng05_fixture_1.png',
                'width': 64,
                'height': 64,
              },
              for (var i = 1; i <= 5; i++)
                {
                  'id': 'synthetic-$i',
                  'type': 1,
                  'title': 'eng05_fixture_$i.png',
                  'width': 64,
                  'height': 64,
                },
            ],
          };
        case 'getThumb':
          final args = call.arguments as Map;
          expect(args['id'], startsWith('synthetic-'));
          return nullThumbnail ? null : Uint8List.fromList([1, 2, 3]);
        default:
          throw StateError('Unexpected native method: ${call.method}');
      }
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  for (final entry in {
    0: PermissionState.unknown,
    1: PermissionState.restricted,
    2: PermissionState.denied,
  }.entries) {
    test('maps ${entry.value.name} without reading albums', () async {
      permission = entry.key;
      final result = await PhotoManagerGalleryProbeSource().load();
      final value = (result as Success<GalleryProbeSnapshot>).value;
      expect(value.permission, entry.value);
      expect(value.photos, isEmpty);
      expect(calls.map((c) => c.method), ['log', 'getPermissionState']);
    });
  }

  for (final entry in {
    3: PermissionState.authorized,
    4: PermissionState.limited,
  }.entries) {
    test('loads only fixtures with ${entry.value.name} access', () async {
      permission = entry.key;
      final result = await PhotoManagerGalleryProbeSource().load();
      final value = (result as Success<GalleryProbeSnapshot>).value;
      expect(value.permission, entry.value);
      expect(value.photos, hasLength(5));
      expect(value.photos.every((p) => p.thumbnail != null), isTrue);
      expect(calls.where((c) => c.method == 'getThumb'), hasLength(5));
      expect(calls.any((c) => c.method == 'requestPermissionExtend'), isFalse);
      // The handler also rejects every original-file or deletion method.
    });
  }

  test('requests image permission only after explicit action', () async {
    permission = 2;
    final result = await PhotoManagerGalleryProbeSource().load(
      requestPermission: true,
    );
    expect(
      (result as Success<GalleryProbeSnapshot>).value.permission,
      PermissionState.denied,
    );
    expect(calls.map((c) => c.method), ['log', 'requestPermissionExtend']);
  });

  test('empty fixture album is distinct from denied access', () async {
    empty = true;
    final result = await PhotoManagerGalleryProbeSource().load();
    final value = (result as Success<GalleryProbeSnapshot>).value;
    expect(value.permission, PermissionState.authorized);
    expect(value.photos, isEmpty);
    expect(calls.any((c) => c.method == 'getAssetListPaged'), isFalse);
  });

  test('missing thumbnails do not remove the fixture record', () async {
    nullThumbnail = true;
    final result = await PhotoManagerGalleryProbeSource().load();
    final value = (result as Success<GalleryProbeSnapshot>).value;
    expect(value.photos, hasLength(5));
    expect(value.photos.every((p) => p.thumbnail == null), isTrue);
  });

  test('revocation during loading discards thumbnails without retry', () async {
    revokeOnRecheck = true;
    final result = await PhotoManagerGalleryProbeSource().load();
    final value = (result as Success<GalleryProbeSnapshot>).value;
    expect(value.permission, PermissionState.denied);
    expect(value.photos, isEmpty);
    expect(calls.where((c) => c.method == 'getAssetPathList'), hasLength(1));
  });

  test('native failures are sanitized', () async {
    fail = true;
    final result = await PhotoManagerGalleryProbeSource().load();
    expect((result as Failed).failure, Failure.galleryUnavailable);
  });
}
