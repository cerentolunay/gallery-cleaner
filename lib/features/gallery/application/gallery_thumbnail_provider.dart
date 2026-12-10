import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../data/thumbnail_loader.dart';
import '../domain/media_id.dart';
import '../gallery_permission_providers.dart';
import '../gallery_repository_providers.dart';
import 'gallery_read_scope.dart';

export '../data/thumbnail_loader.dart' show ThumbnailRequest;

final thumbnailLoaderProvider = Provider.autoDispose<ThumbnailLoader>((ref) {
  ref.watch(galleryReadScopeProvider);
  final loader = ThumbnailLoader(
    repository: ref.watch(galleryRepositoryProvider),
    onEvict: (bytes, disposed) => PaintingBinding.instance.imageCache.evict(
      MemoryImage(bytes),
      includeLive: disposed,
    ),
  );
  ref.onDispose(loader.dispose);
  return loader;
});

final sizedGalleryThumbnailProvider = FutureProvider.autoDispose
    .family<Uint8List?, ThumbnailRequest>((ref, request) async {
      if (!ref.watch(galleryPermissionProvider).canRead) return null;
      final result = await ref.watch(thumbnailLoaderProvider).load(request);
      return switch (result) {
        Success(:final value) => value,
        Failed() => throw StateError('Preview unavailable'),
      };
    }, retry: (_, _) => null);

// Compatibility for the isolated ENG-09 probe and its existing tests.
final galleryThumbnailProvider = FutureProvider.autoDispose
    .family<Uint8List?, MediaId>((ref, id) async {
      try {
        return await ref.watch(
          sizedGalleryThumbnailProvider((id: id, size: 192)).future,
        );
      } catch (_) {
        return null;
      }
    }, retry: (_, _) => null);

int galleryThumbnailSize(double logicalWidth, double pixelRatio) {
  final desired = (logicalWidth * pixelRatio).ceil();
  for (final size in [192, 384, 768, 1024]) {
    if (desired <= size) return size;
  }
  return 1024;
}
