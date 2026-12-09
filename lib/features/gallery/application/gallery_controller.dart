import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../domain/asset_page.dart';
import '../domain/gallery_filter.dart';
import '../domain/media_id.dart';
import '../gallery_permission_providers.dart';
import '../gallery_repository_providers.dart';

/// AsyncValue exposes loading, failure, empty and data separately to the view.
final galleryControllerProvider = AsyncNotifierProvider.autoDispose
    .family<GalleryController, AssetPage, GalleryFilter>(GalleryController.new);

final galleryThumbnailProvider = FutureProvider.autoDispose
    .family<Uint8List?, MediaId>((ref, id) async {
      final permission = ref.watch(galleryPermissionProvider);
      if (!permission.canRead) return null;
      final repository = ref.watch(galleryRepositoryProvider);
      final result = await repository.thumbnail(id, size: 192);
      return switch (result) {
        Success(:final value) => value,
        Failed() => null,
      };
    });

class GalleryController extends AsyncNotifier<AssetPage> {
  GalleryController(this.filter);
  final GalleryFilter filter;

  @override
  Future<AssetPage> build() async {
    final access = ref.watch(galleryPermissionProvider);
    if (!access.canRead) return AssetPage(items: const []);
    final repository = ref.watch(galleryRepositoryProvider);
    final subscription = repository.observeChanges().listen(
      (_) => ref.invalidateSelf(),
      onError: (Object error) {
        // A notification failure must not cause an automatic retry loop.
      },
    );
    ref.onDispose(subscription.cancel);
    final result = await repository.pageAssets(filter: filter, limit: 50);
    return switch (result) {
      Success<AssetPage>(:final value) => value,
      Failed<AssetPage>() => throw StateError('Gallery unavailable'),
    };
  }
}
