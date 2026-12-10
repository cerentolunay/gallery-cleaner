import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../domain/asset_page.dart';
import '../domain/gallery_filter.dart';
import '../gallery_permission_providers.dart';
import '../gallery_repository_providers.dart';
import 'gallery_read_scope.dart';

export 'gallery_thumbnail_provider.dart' show galleryThumbnailProvider;

/// AsyncValue exposes loading, failure, empty and data separately to the view.
final galleryControllerProvider = AsyncNotifierProvider.autoDispose
    .family<GalleryController, AssetPage, GalleryFilter>(
      GalleryController.new,
      retry: (_, _) => null,
    );

class GalleryController extends AsyncNotifier<AssetPage> {
  GalleryController(this.filter);
  final GalleryFilter filter;

  @override
  Future<AssetPage> build() async {
    ref.watch(galleryReadScopeProvider);
    final access = ref.watch(galleryPermissionProvider);
    if (!access.canRead) return AssetPage(items: const []);
    final repository = ref.watch(galleryRepositoryProvider);
    final result = await repository.pageAssets(filter: filter, limit: 50);
    return switch (result) {
      Success<AssetPage>(:final value) => value,
      Failed<AssetPage>() => throw StateError('Gallery unavailable'),
    };
  }
}
