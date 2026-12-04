import 'dart:typed_data';

import '../../../core/result.dart';
import '../domain/asset_page.dart';
import '../domain/gallery_filter.dart';
import '../domain/gallery_repository.dart';
import '../domain/media_id.dart';
import '../domain/media_ref.dart';
import '../domain/permission_state.dart';

typedef _Fixture = ({MediaRef media, String albumId});

final class FakeGalleryRepository implements GalleryRepository {
  static const _albums = [
    GalleryAlbum(id: 'camera', name: 'Camera'),
    GalleryAlbum(id: 'screenshots', name: 'Screenshots'),
  ];

  final List<_Fixture> _photos = List.generate(10, _fixture)
    ..sort((left, right) => _compareMedia(left.media, right.media));

  @override
  Future<Result<PermissionState>> permission() async =>
      const Success(PermissionState.authorized);

  @override
  Future<Result<PermissionState>> requestPermission() => permission();

  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() async =>
      const Success(_albums);

  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) async {
    if (limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'Must be positive');
    }

    final matching = [
      for (final photo in _photos)
        if ((filter.albumId == null || filter.albumId == photo.albumId) &&
            filter.matchesCaptureTime(photo.media.capturedAt))
          photo.media,
    ];

    var start = 0;
    if (cursor != null) {
      final cursorIndex = matching.indexWhere((media) => media.id == cursor);
      if (cursorIndex == -1) return const Failed(Failure.invalidCursor);
      start = cursorIndex + 1;
    }

    final remaining = matching.length - start;
    final end = start + (limit < remaining ? limit : remaining);
    return Success(
      AssetPage(
        items: matching.getRange(start, end),
        nextCursor: end < matching.length ? matching[end - 1].id : null,
      ),
    );
  }

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) async =>
      const Success(null);

  @override
  Future<Result<MediaRef?>> resolve(MediaId id) async {
    for (final photo in _photos) {
      if (photo.media.id == id) return Success(photo.media);
    }
    return const Success(null);
  }

  @override
  Stream<void> observeChanges() => const Stream.empty();

  static _Fixture _fixture(int index) {
    final number = index + 1;
    return (
      media: MediaRef(
        id: MediaId(
          platform: MediaPlatform.android,
          nativeId: 'fixture-${number.toString().padLeft(2, '0')}',
          volume: 'external_primary',
        ),
        capturedAt: number == 10
            ? null
            : DateTime.utc(2026, 1, number == 8 ? 7 : number),
        width: 1200,
        height: 800,
        bytes: number == 1 ? null : number * 1024,
        isFavorite: number == 1 ? null : number % 3 == 0,
      ),
      albumId: index.isEven ? 'camera' : 'screenshots',
    );
  }

  static int _compareMedia(MediaRef left, MediaRef right) {
    final leftDate = left.capturedAt;
    final rightDate = right.capturedAt;
    if (leftDate == null && rightDate != null) return 1;
    if (rightDate == null && leftDate != null) return -1;
    if (leftDate != null && rightDate != null) {
      final byDate = rightDate.compareTo(leftDate);
      if (byDate != 0) return byDate;
    }
    return left.id.compareTo(right.id);
  }
}
