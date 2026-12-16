import 'dart:typed_data';

import '../../../core/result.dart';
import 'asset_page.dart';
import 'gallery_filter.dart';
import 'media_id.dart';
import 'media_ref.dart';
import 'permission_state.dart';

final class GalleryAlbum {
  const GalleryAlbum({
    required this.id,
    required this.name,
    this.assetCount,
    this.isAll = false,
  });

  final String id;
  final String name;

  /// Native image count for this permission scope; null means unavailable.
  final int? assetCount;

  /// Native aggregate collection. Album counts must never be summed as a total.
  final bool isAll;
}

abstract interface class GalleryRepository {
  Future<Result<PermissionState>> permission();
  Future<Result<PermissionState>> requestPermission();
  Future<Result<List<GalleryAlbum>>> listAlbums();

  /// Orders photos newest first, then by identity for ties. Unknown dates
  /// come last. Start with a null cursor when the filter changes.
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  });

  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size});
  Future<Result<MediaRef?>> resolve(MediaId id);
  Stream<void> observeChanges();
}
