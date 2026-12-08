import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/data/fake_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

class ControlledGalleryRepository implements GalleryRepository {
  final fake = FakeGalleryRepository();
  final pages = Queue<Future<Result<AssetPage>>>();
  final thumbnails = Queue<Future<Result<Uint8List?>>>();
  final changes = StreamController<void>.broadcast();
  var pageCalls = 0;
  var thumbnailCalls = 0;

  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) {
    pageCalls++;
    return pages.isEmpty
        ? fake.pageAssets(filter: filter, cursor: cursor, limit: limit)
        : pages.removeFirst();
  }

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) {
    thumbnailCalls++;
    return thumbnails.isEmpty
        ? Future.value(const Success(null))
        : thumbnails.removeFirst();
  }

  @override
  Future<Result<PermissionState>> permission() => fake.permission();
  @override
  Future<Result<PermissionState>> requestPermission() =>
      fake.requestPermission();
  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() => fake.listAlbums();
  @override
  Future<Result<MediaRef?>> resolve(MediaId id) => fake.resolve(id);
  @override
  Stream<void> observeChanges() => changes.stream;
}
