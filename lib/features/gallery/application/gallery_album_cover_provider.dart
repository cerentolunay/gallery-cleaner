import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../domain/asset_page.dart';
import '../domain/gallery_filter.dart';
import '../domain/media_ref.dart';
import '../gallery_permission_providers.dart';
import '../gallery_repository_providers.dart';
import 'gallery_read_scope.dart';

/// Only visible album choices subscribe. Covers read one metadata item and use
/// the same bounded thumbnail loader as the photo preview. No original is read.
final galleryAlbumCoverProvider = FutureProvider.autoDispose
    .family<MediaRef?, String>((ref, albumId) async {
      final scope = ref.watch(galleryReadScopeProvider);
      if (!ref.watch(galleryPermissionProvider).canRead) return null;
      final result = await ref
          .watch(galleryRepositoryProvider)
          .pageAssets(filter: GalleryFilter(albumId: albumId), limit: 1);
      if (!ref.mounted ||
          !ref.read(galleryPermissionProvider).canRead ||
          !identical(scope, ref.read(galleryReadScopeProvider))) {
        return null;
      }
      return switch (result) {
        Success<AssetPage>(:final value) => value.items.firstOrNull,
        Failed<AssetPage>() => null,
      };
    }, retry: (_, _) => null);
