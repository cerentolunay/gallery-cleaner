import 'package:photo_manager/photo_manager.dart' as pm;
import 'dart:typed_data';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

/// Real native adapter, fenced to the user's existing synthetic fixture album.
/// Neither all-photo fallback nor native trash capabilities are exposed.
class FixtureGalleryFence implements GalleryRepository {
  FixtureGalleryFence(this.delegate);
  final GalleryRepository delegate;
  String? _album;
  final _allowed = <MediaId>{};
  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() async {
    final result = await delegate.listAlbums();
    if (result is! Success<List<GalleryAlbum>>) return result;
    final fixtures = result.value
        .where((a) => a.name == 'GalleryCleaner_ENG05_Fixtures')
        .toList();
    if (fixtures.length != 1) {
      throw StateError('Exactly one synthetic fixture album required');
    }
    _album = fixtures.single.id;
    return Success(fixtures);
  }

  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) async {
    if (_album == null || filter.albumId != _album) {
      throw StateError('Non-fixture gallery query refused');
    }
    final result = await delegate.pageAssets(
      filter: filter,
      cursor: cursor,
      limit: limit,
    );
    if (result is Success<AssetPage>) {
      for (final media in result.value.items) {
        final asset = await pm.AssetEntity.fromId(media.id.nativeId);
        if (asset == null ||
            !RegExp(
              r'^eng05_fixture_[1-5]\.png$',
            ).hasMatch(asset.title ?? '')) {
          throw StateError(
            'Non-fixture asset metadata refused before thumbnail access',
          );
        }
      }
      _allowed.addAll(result.value.items.map((e) => e.id));
    }
    return result;
  }

  @override
  Future<Result<MediaRef?>> resolve(MediaId id) => _allowed.contains(id)
      ? delegate.resolve(id)
      : Future.value(const Failed(Failure.galleryUnavailable));
  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) =>
      _allowed.contains(id)
      ? delegate.thumbnail(id, size: size)
      : Future.value(const Failed(Failure.galleryUnavailable));
  @override
  Future<Result<PermissionState>> permission() => delegate.permission();
  @override
  Future<Result<PermissionState>> requestPermission() async =>
      const Failed(Failure.galleryUnavailable);
  @override
  Stream<void> observeChanges() => delegate.observeChanges();
}
