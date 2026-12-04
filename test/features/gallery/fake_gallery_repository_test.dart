import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/data/fake_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

void main() {
  late GalleryRepository repository;

  setUp(() => repository = FakeGalleryRepository());

  test('paginates all ten photos in a stable order without repeats', () async {
    const expected = [
      'fixture-09',
      'fixture-07',
      'fixture-08',
      'fixture-06',
      'fixture-05',
      'fixture-04',
      'fixture-03',
      'fixture-02',
      'fixture-01',
      'fixture-10',
    ];
    final filter = GalleryFilter();
    final collected = <String>[];
    MediaId? cursor;

    for (final expectedSize in [3, 3, 3, 1]) {
      final result = await repository.pageAssets(
        filter: filter,
        cursor: cursor,
        limit: 3,
      );
      final page = (result as Success<AssetPage>).value;
      expect(page.items, hasLength(expectedSize));
      collected.addAll(page.items.map((media) => media.id.nativeId));

      cursor = page.nextCursor;
      expect(cursor, expectedSize == 3 ? page.items.last.id : isNull);
    }

    expect(collected, expected);
    expect(collected.toSet(), hasLength(10));
  });

  test('combines album and [start, end) filters across pages', () async {
    final filter = GalleryFilter(
      albumId: 'camera',
      startInclusive: DateTime.utc(2026, 1, 3),
      endExclusive: DateTime.utc(2026, 1, 9),
    );
    final result = await repository.pageAssets(filter: filter, limit: 2);
    final first = (result as Success<AssetPage>).value;
    expect(first.items.map((media) => media.id.nativeId), [
      'fixture-07',
      'fixture-05',
    ]);
    expect(first.nextCursor, isNotNull);

    final next = await repository.pageAssets(
      filter: filter,
      cursor: first.nextCursor,
      limit: 2,
    );
    final last = (next as Success<AssetPage>).value;
    expect(last.items.single.id.nativeId, 'fixture-03');
    expect(last.nextCursor, isNull);
  });

  test(
    'preserves null timestamps without a date filter and excludes them with one',
    () async {
      final filter = GalleryFilter(albumId: 'screenshots');
      final result = await repository.pageAssets(filter: filter, limit: 20);
      final undated = (result as Success<AssetPage>).value.items.last;
      expect(undated.id.nativeId, 'fixture-10');
      expect(undated.capturedAt, isNull);

      final bounded = await repository.pageAssets(
        filter: GalleryFilter(
          albumId: filter.albumId,
          startInclusive: DateTime.utc(2026, 1),
        ),
        limit: 20,
      );
      expect((bounded as Success<AssetPage>).value.items, hasLength(4));
    },
  );

  test('reports invalid cursors and rejects non-positive limits', () async {
    const cursor = MediaId(platform: MediaPlatform.ios, nativeId: 'fixture-01');
    final filter = GalleryFilter();
    final result = await repository.pageAssets(
      filter: filter,
      cursor: cursor,
      limit: 3,
    );

    expect(
      result,
      isA<Failed<AssetPage>>().having(
        (failed) => failed.failure,
        'failure',
        Failure.invalidCursor,
      ),
    );
    await expectLater(
      repository.pageAssets(filter: filter, limit: 0),
      throwsArgumentError,
    );
  });

  test('an unknown album produces an empty page without a cursor', () async {
    final result = await repository.pageAssets(
      filter: GalleryFilter(albumId: 'missing-album'),
      limit: 10,
    );
    final page = (result as Success<AssetPage>).value;

    expect(page.items, isEmpty);
    expect(page.nextCursor, isNull);
  });

  test(
    'returns no thumbnail bytes and preserves nullable metadata on lookup',
    () async {
      const id = MediaId(
        platform: MediaPlatform.android,
        nativeId: 'fixture-01',
        volume: 'external_primary',
      );
      final result = await repository.resolve(id);
      final media = (result as Success<MediaRef?>).value!;

      expect(media.bytes, isNull);
      expect(media.isFavorite, isNull);
      final thumbnail = await repository.thumbnail(id, size: 120);
      expect((thumbnail as Success<Uint8List?>).value, isNull);
      expect(
        (await repository.permission() as Success<PermissionState>).value,
        PermissionState.authorized,
      );
      final albums =
          await repository.listAlbums() as Success<List<GalleryAlbum>>;
      expect(albums.value.map((album) => album.id), ['camera', 'screenshots']);
    },
  );
}
