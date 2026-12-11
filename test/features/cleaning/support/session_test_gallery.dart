import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

final sessionFixtureTime = DateTime.utc(2026, 12, 10, 10, 0, 0, 123);

MediaRef sessionFixturePhoto(
  int number, {
  DateTime? capturedAt,
  bool unknownDate = false,
  String volume = 'external',
  MediaPlatform platform = MediaPlatform.android,
}) => MediaRef(
  id: MediaId(
    platform: platform,
    nativeId: (900000 + number).toString(),
    volume: volume,
  ),
  capturedAt: unknownDate
      ? null
      : capturedAt ?? sessionFixtureTime.subtract(Duration(seconds: number)),
);

/// Generates only the requested metadata page; even 50k fixtures need no list.
final class SessionTestGallery implements GalleryRepository {
  SessionTestGallery({this.count = 3, this.enablePhotoReads = false});
  final bool enablePhotoReads;

  int count;
  final pages = Queue<Result<AssetPage>>();
  final changes = StreamController<void>.broadcast(sync: true);
  FutureOr<Result<AssetPage>> Function(
    GalleryFilter filter,
    MediaId? cursor,
    int limit,
    int call,
  )?
  onPage;
  int pageCalls = 0;
  int maxRequested = 0;
  int maxReturned = 0;
  int forbiddenCalls = 0;
  GalleryFilter? lastFilter;

  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) async {
    pageCalls++;
    lastFilter = filter;
    if (limit > maxRequested) maxRequested = limit;
    final read = onPage;
    final result = read != null
        ? await read(filter, cursor, limit, pageCalls)
        : pages.isNotEmpty
        ? pages.removeFirst()
        : _generated(cursor, limit);
    if (result case Success<AssetPage>(:final value)) {
      if (value.items.length > maxReturned) maxReturned = value.items.length;
    }
    return result;
  }

  Result<AssetPage> _generated(MediaId? cursor, int limit) {
    final start = cursor == null ? 0 : int.parse(cursor.nativeId) - 900000 + 1;
    final end = (start + limit).clamp(0, count);
    return Success(
      AssetPage(
        items: [
          for (var index = start; index < end; index++)
            sessionFixturePhoto(index),
        ],
        nextCursor: end < count ? sessionFixturePhoto(end - 1).id : null,
      ),
    );
  }

  @override
  Stream<void> observeChanges() => changes.stream;

  @override
  Future<Result<PermissionState>> permission() async =>
      const Success(PermissionState.authorized);

  @override
  Future<Result<PermissionState>> requestPermission() async {
    forbiddenCalls++;
    throw StateError('Snapshot must not request permission');
  }

  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() async {
    forbiddenCalls++;
    throw StateError('Snapshot must use the chosen filter');
  }

  @override
  Future<Result<MediaRef?>> resolve(MediaId id) async {
    if (enablePhotoReads) {
      for (var index = 0; index < count; index++) {
        final photo = sessionFixturePhoto(index);
        if (photo.id == id) return Success(photo);
      }
      return const Success(null);
    }
    forbiddenCalls++;
    throw StateError('Snapshot must not resolve original media');
  }

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) async {
    if (enablePhotoReads) return const Success(null);
    forbiddenCalls++;
    throw StateError('Snapshot must not load thumbnails');
  }
}
