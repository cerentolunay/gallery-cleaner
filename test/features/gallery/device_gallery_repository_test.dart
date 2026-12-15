import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_manager/photo_manager.dart' as pm;
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/data/device_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

import 'support/fake_gallery_permission_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.fluttercandies/photo_manager');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  late FakeGalleryPermissionGateway permissions;
  late DeviceGalleryRepository repository;
  var current = true;
  var sdk = '36';
  var empty = false;
  var unavailable = false;
  var count = 5;
  var sparse = false;
  var missing = false;
  var resolvedVideo = false;
  Completer<void>? pending;
  Completer<void>? versionPending;
  void Function()? afterAlbums;
  void Function()? afterPage;
  void Function()? afterCount;
  Map<String, Object?> asset(int number, {int type = 1}) => {
    'id': '$number',
    'type': type,
    'width': number == 5 ? 0 : 1200,
    'height': number == 5 ? 0 : 800,
    'createDt': number == 5 ? 0 : 1768000000 - number,
    'is_favorite': number == 2,
    'is_trashed': false,
  };
  const id = MediaId(
    platform: MediaPlatform.android,
    nativeId: '1',
    volume: 'external',
  );
  Future<Result<AssetPage>> page({
    MediaId? cursor,
    int limit = 50,
    GalleryFilter? filter,
  }) => repository.pageAssets(
    filter: filter ?? GalleryFilter(),
    cursor: cursor,
    limit: limit,
  );

  setUp(() {
    calls.clear();
    current = true;
    sdk = '36';
    empty = false;
    unavailable = false;
    count = 5;
    sparse = false;
    missing = false;
    resolvedVideo = false;
    pending = null;
    versionPending = null;
    afterAlbums = null;
    afterPage = null;
    afterCount = null;
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    repository = DeviceGalleryRepository(
      permissions: permissions,
      isCurrent: () => current,
    );
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (unavailable) {
        throw PlatformException(code: 'synthetic', message: 'private-detail');
      }
      switch (call.method) {
        case 'systemVersion':
          await versionPending?.future;
          return sdk;
        case 'getAssetPathList':
          afterAlbums?.call();
          expect((call.arguments as Map)['type'], 1);
          return {
            'data': empty
                ? []
                : [
                    {
                      'id': 'fixtures',
                      'name': 'Generated fixtures',
                      'assetCount': count,
                      'isAll':
                          (call.arguments as Map)['onlyAll'] == true ||
                          (call.arguments as Map)['hasAll'] == true,
                    },
                  ],
          };
        case 'getAssetCountFromPath':
          afterCount?.call();
          return count;
        case 'getAssetListPaged':
          expect((call.arguments as Map)['type'], 1);
          expect((call.arguments as Map)['size'], 50);
          await pending?.future;
          afterPage?.call();
          final nativePage = (call.arguments as Map)['page'] as int;
          final where =
              (((call.arguments as Map)['option'] as Map)['child']
                      as Map)['where']
                  as String;
          final keysetId = RegExp(
            "CAST\\(_id AS TEXT\\) > '([0-9]+)'",
          ).firstMatch(where)?.group(1);
          final keyset = keysetId == null ? 0 : int.parse(keysetId);
          return {
            'data': sparse
                ? [if (nativePage == 1) asset(51)]
                : [
                    for (var i = keyset + 1; i <= 5; i++) asset(i),
                    asset(6, type: 2),
                  ],
          };
        case 'fetchEntityProperties':
          final number = int.parse((call.arguments as Map)['id'] as String);
          return missing || number > 5
              ? null
              : asset(number, type: resolvedVideo ? 2 : 1);
        case 'getThumb':
          return Uint8List.fromList([1, 2, 3]);
        case 'notify':
          return true;
        default:
          fail('Forbidden/unexpected native API: ${call.method}');
      }
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'album summaries use native image counts without enumerating assets',
    () async {
      final result =
          await repository.listAlbums() as Success<List<GalleryAlbum>>;
      expect(result.value.single.assetCount, 5);
      expect(result.value.single.isAll, isTrue);
      expect(calls.map((call) => call.method), [
        'systemVersion',
        'getAssetPathList',
        'getAssetCountFromPath',
      ]);
      final arguments =
          calls
                  .firstWhere((call) => call.method == 'getAssetPathList')
                  .arguments
              as Map;
      expect(arguments['hasAll'], isTrue);
      expect(arguments['option'].toString(), contains('media_type = 1'));
      expect(arguments['option'].toString(), contains('is_trashed = 0'));
      expect(permissions.requestCalls, 0);
    },
  );

  test('limited album summaries expose only the native scoped count', () async {
    permissions.access = accessFor(PermissionState.limited);
    count = 2;
    final result = await repository.listAlbums() as Success<List<GalleryAlbum>>;
    expect(result.value.single.assetCount, 2);
    expect(permissions.requestCalls, 0);
    expect(permissions.manageCalls, 0);
  });

  test('an unavailable native count is not displayed as zero', () async {
    count = -1;
    final result = await repository.listAlbums() as Success<List<GalleryAlbum>>;
    expect(result.value.single.assetCount, isNull);
  });

  test('album summary revision loss prevents count reads', () async {
    afterAlbums = () => current = false;
    expect(await repository.listAlbums(), isA<Failed<List<GalleryAlbum>>>());
    expect(
      calls.any((call) => call.method == 'getAssetCountFromPath'),
      isFalse,
    );
  });

  test(
    'permission revoked during count never publishes album metadata',
    () async {
      afterCount = () => permissions.access = accessFor(PermissionState.denied);
      expect(await repository.listAlbums(), isA<Failed<List<GalleryAlbum>>>());
      expect(calls.any((call) => call.method == 'getAssetListPaged'), isFalse);
    },
  );

  test(
    'five images map with UTC date, identity, favorite and nullable metadata',
    () async {
      final result = (await page() as Success<AssetPage>).value;
      expect(result.items, hasLength(5));
      expect(result.items.first.id, id);
      expect(result.items.first.capturedAt!.isUtc, isTrue);
      expect(result.items[1].isFavorite, isTrue);
      expect(result.items.last.capturedAt, isNull);
      expect(result.items.last.width, isNull);
      expect(result.items.last.height, isNull);
      expect(result.items.every((photo) => photo.bytes == null), isTrue);
      expect(result.nextCursor, isNull);
      expect(calls.any((call) => call.method == 'getThumb'), isFalse);
      expect(permissions.requestCalls, 0);
    },
  );

  test(
    'native filter excludes videos/trash and orders dates then lexical IDs',
    () async {
      await page();
      final args =
          calls
                  .firstWhere((call) => call.method == 'getAssetListPaged')
                  .arguments
              as Map;
      final option = args['option'] as Map;
      expect(option.toString(), contains('media_type = 1'));
      expect(option.toString(), contains('is_trashed = 0'));
      expect(option.toString(), contains('CASE WHEN'));
      expect(option.toString(), contains('CAST(_id AS TEXT)'));
    },
  );

  test('empty gallery is success without asset queries', () async {
    empty = true;
    expect((await page() as Success<AssetPage>).value.items, isEmpty);
    expect(calls.map((call) => call.method), [
      'systemVersion',
      'getAssetPathList',
    ]);
  });

  for (final state in [
    PermissionState.denied,
    PermissionState.restricted,
    PermissionState.unknown,
  ]) {
    test('$state performs no media calls', () async {
      permissions.access = accessFor(state);
      expect(await page(), isA<Failed<AssetPage>>());
      expect(await repository.listAlbums(), isA<Failed>());
      expect(await repository.resolve(id), isA<Failed>());
      expect(await repository.thumbnail(id, size: 192), isA<Failed>());
      expect(calls, isEmpty);
      expect(permissions.requestCalls, 0);
    });
  }

  test(
    'limited grant reads only image APIs and never requests wider access',
    () async {
      permissions.access = accessFor(PermissionState.limited);
      expect(await page(), isA<Success<AssetPage>>());
      expect(permissions.requestCalls, 0);
    },
  );

  test('permission revoked after native load discards every item', () async {
    afterPage = () => permissions.access = accessFor(PermissionState.denied);
    expect(await page(), isA<Failed<AssetPage>>());
  });

  test(
    'expired revision rejects a pending response even with full native grant',
    () async {
      pending = Completer<void>();
      final future = page();
      await Future<void>.delayed(Duration.zero);
      current = false;
      pending!.complete();
      expect(await future, isA<Failed<AssetPage>>());
    },
  );

  test('closed revision does not even query native permission', () async {
    current = false;
    expect(await page(), isA<Failed<AssetPage>>());
    expect(permissions.checkCalls, 0);
    expect(calls, isEmpty);
  });

  test(
    'native exceptions become a typed failure without exposing native text',
    () async {
      unavailable = true;
      final result = await page();
      expect((result as Failed).failure, Failure.galleryUnavailable);
    },
  );

  test('cursor continues after last item; unknown cursor fails', () async {
    final first = (await page(limit: 2) as Success<AssetPage>).value;
    final next =
        (await page(limit: 2, cursor: first.nextCursor) as Success<AssetPage>)
            .value;
    expect(first.items.map((photo) => photo.id.nativeId), ['1', '2']);
    expect(next.items.map((photo) => photo.id.nativeId), ['3', '4']);
    final unknown = await page(
      cursor: const MediaId(
        platform: MediaPlatform.android,
        nativeId: '99',
        volume: 'external',
      ),
    );
    expect((unknown as Failed).failure, Failure.invalidCursor);
  });

  test('short native pages do not hide later valid records', () async {
    count = 51;
    sparse = true;
    final result = (await page() as Success<AssetPage>).value;
    expect(result.items.single.id.nativeId, '51');
    expect(
      calls.where((call) => call.method == 'getAssetListPaged'),
      hasLength(2),
    );
  });

  test(
    'produced cursor starts the next native query at page zero with keyset',
    () async {
      final first = (await page(limit: 2) as Success<AssetPage>).value;
      calls.clear();
      final second =
          (await page(limit: 2, cursor: first.nextCursor) as Success<AssetPage>)
              .value;
      expect(second.items.map((p) => p.id.nativeId), ['3', '4']);
      final reads = calls
          .where((c) => c.method == 'getAssetListPaged')
          .toList();
      expect(reads, hasLength(1));
      final args = reads.single.arguments as Map;
      expect(args['page'], 0);
      expect(args['option'].toString(), contains("CAST(_id AS TEXT) > '2'"));
      expect(args['option'].toString(), contains('IS NULL'));
      expect(calls.any((c) => c.method == 'fetchEntityProperties'), isTrue);
      expect(calls.any((c) => c.method == 'getThumb'), isFalse);
    },
  );

  test(
    'removed produced cursor fails safely without enumerating a new page',
    () async {
      final first = (await page(limit: 2) as Success<AssetPage>).value;
      calls.clear();
      missing = true;
      expect(
        (await page(cursor: first.nextCursor) as Failed).failure,
        Failure.invalidCursor,
      );
      expect(calls.any((c) => c.method == 'getAssetListPaged'), isFalse);
    },
  );

  test('missing selected album never falls back to all photos', () async {
    final result =
        (await page(filter: GalleryFilter(albumId: 'absent'))
                as Success<AssetPage>)
            .value;
    expect(result.items, isEmpty);
    expect(calls.any((call) => call.method == 'getAssetListPaged'), isFalse);
  });

  test(
    'date filter is start inclusive and end exclusive, with unknown excluded',
    () async {
      final result =
          (await page(
                    filter: GalleryFilter(
                      startInclusive: DateTime.fromMillisecondsSinceEpoch(
                        1767999997 * 1000,
                        isUtc: true,
                      ),
                      endExclusive: DateTime.fromMillisecondsSinceEpoch(
                        1767999999 * 1000,
                        isUtc: true,
                      ),
                    ),
                  )
                  as Success<AssetPage>)
              .value;
      expect(result.items.map((photo) => photo.id.nativeId), ['2', '3']);
    },
  );

  test(
    'unsupported favorite remains null and old Android avoids trash column',
    () async {
      sdk = '28';
      final result = (await page() as Success<AssetPage>).value;
      expect(result.items.every((photo) => photo.isFavorite == null), isTrue);
      final args =
          calls
                  .firstWhere((call) => call.method == 'getAssetPathList')
                  .arguments
              as Map;
      expect(args['option'].toString(), isNot(contains('is_trashed')));
      expect(args['option'].toString(), isNot(contains('datetaken')));
    },
  );

  test(
    'invalid native IDs and other volumes cannot resolve or thumbnail',
    () async {
      for (final invalid in [
        const MediaId(
          platform: MediaPlatform.android,
          nativeId: '/private/path',
          volume: 'external',
        ),
        const MediaId(
          platform: MediaPlatform.android,
          nativeId: '1',
          volume: 'external_primary',
        ),
        const MediaId(platform: MediaPlatform.ios, nativeId: '1'),
      ]) {
        expect(
          (await repository.resolve(invalid) as Success<MediaRef?>).value,
          isNull,
        );
        expect(
          (await repository.thumbnail(invalid, size: 192)
                  as Success<Uint8List?>)
              .value,
          isNull,
        );
      }
      expect(calls, isEmpty);
    },
  );

  test('missing or video asset is not a photo', () async {
    missing = true;
    expect((await repository.resolve(id) as Success<MediaRef?>).value, isNull);
    missing = false;
    resolvedVideo = true;
    expect((await repository.resolve(id) as Success<MediaRef?>).value, isNull);
    expect(
      (await repository.thumbnail(id, size: 192) as Success<Uint8List?>).value,
      isNull,
    );
    expect(calls.any((call) => call.method == 'getThumb'), isFalse);
  });

  test(
    'thumbnail loads requested bounded preview, never original bytes',
    () async {
      final result = await repository.thumbnail(id, size: 192);
      expect((result as Success<Uint8List?>).value, [1, 2, 3]);
      expect(calls.map((call) => call.method), [
        'fetchEntityProperties',
        'systemVersion',
        'getThumb',
      ]);
    },
  );

  test('invalid sizes and page limits fail before any native access', () async {
    expect(() => repository.thumbnail(id, size: 0), throwsArgumentError);
    expect(() => repository.thumbnail(id, size: 2049), throwsArgumentError);
    await expectLater(page(limit: 0), throwsArgumentError);
    expect(calls, isEmpty);
  });

  test('trashed images and invalid identifiers are rejected by mapper', () {
    for (final asset in [
      pm.AssetEntity(
        id: '1',
        typeInt: 1,
        width: 10,
        height: 10,
        isTrashed: true,
      ),
      pm.AssetEntity(id: 'file.png', typeInt: 1, width: 10, height: 10),
    ]) {
      expect(
        DeviceGalleryRepository.mapAsset(asset, supportsFavorites: false),
        isNull,
      );
    }
  });
  test(
    'change subscription is permission-gated and cancellation removes its callback',
    () async {
      var changes = 0;
      final subscription = repository.observeChanges().listen((_) => changes++);
      await Future<void>.delayed(Duration.zero);
      void emitChange() => ServicesBinding.instance.channelBuffers.push(
        'com.fluttercandies/photo_manager/notify',
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('change'),
        ),
        (_) {},
      );
      emitChange();
      await Future<void>.delayed(Duration.zero);
      expect(changes, 1);
      current = false;
      emitChange();
      await Future<void>.delayed(Duration.zero);
      expect(changes, 1);
      await subscription.cancel();
      current = true;
      emitChange();
      await Future<void>.delayed(Duration.zero);
      expect(changes, 1);
    },
  );

  test('denied observation does not register native notifications', () async {
    permissions.access = accessFor(PermissionState.denied);
    final subscription = repository.observeChanges().listen(
      (_) => fail('No change expected'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(calls, isEmpty);
    await subscription.cancel();
  });
  test(
    'revocation during SDK lookup prevents starting album enumeration',
    () async {
      versionPending = Completer<void>();
      final future = page();
      await Future<void>.delayed(Duration.zero);
      current = false;
      versionPending!.complete();
      expect(await future, isA<Failed<AssetPage>>());
      expect(calls.map((call) => call.method), ['systemVersion']);
    },
  );

  test(
    'revocation during album enumeration prevents count and asset reads',
    () async {
      afterAlbums = () => current = false;
      expect(await page(), isA<Failed<AssetPage>>());
      expect(
        calls.any((call) => call.method == 'getAssetCountFromPath'),
        isFalse,
      );
      expect(calls.any((call) => call.method == 'getAssetListPaged'), isFalse);
    },
  );
}
