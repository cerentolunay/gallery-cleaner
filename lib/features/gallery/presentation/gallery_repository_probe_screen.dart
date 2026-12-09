import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../application/gallery_controller.dart';
import '../domain/gallery_filter.dart';
import '../domain/gallery_repository.dart';
import '../domain/media_ref.dart';
import '../gallery_permission_providers.dart';
import '../gallery_repository_providers.dart';
import 'gallery_permission_gate.dart';

final _fixtureFilterProvider = FutureProvider.autoDispose<GalleryFilter?>((
  ref,
) async {
  final access = ref.watch(galleryPermissionProvider);
  if (!access.canRead) return null;
  final repository = ref.watch(galleryRepositoryProvider);
  final result = await repository.listAlbums();
  if (result is! Success<List<GalleryAlbum>>) {
    throw StateError('Gallery unavailable');
  }
  final album = result.value
      .where((album) => album.name == 'GalleryCleaner_ENG05_Fixtures')
      .firstOrNull;
  return album == null ? null : GalleryFilter(albumId: album.id);
});

/// Technical acceptance screen: only generated ENG-05 fixture album is read.
class GalleryRepositoryProbeScreen extends ConsumerWidget {
  const GalleryRepositoryProbeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('ENG-09 gallery repository probe')),
    body: GalleryPermissionGate(
      accessibleBuilder: (_, access) => Column(
        children: [
          const Text('Generated fixtures only. No deletion.'),
          Expanded(
            child: Consumer(
              builder: (_, ref, _) {
                final filter = ref.watch(_fixtureFilterProvider);
                return filter.when(
                  skipLoadingOnReload: false,
                  skipLoadingOnRefresh: false,
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) =>
                      const Center(child: Text('Gallery unavailable')),
                  data: (value) => value == null
                      ? const Center(
                          child: Text('Fixture album is empty or absent'),
                        )
                      : GalleryRepositoryView(filter: value),
                );
              },
            ),
          ),
        ],
      ),
      blockedBuilder: (_, access) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Photo access: ${access.permission.name}'),
            FilledButton(
              onPressed: access.canRequest
                  ? ref
                        .read(galleryPermissionProvider.notifier)
                        .requestPermission
                  : null,
              child: const Text('Request photo access'),
            ),
            OutlinedButton(
              onPressed: access.canOpenSettings
                  ? ref.read(galleryPermissionProvider.notifier).openSettings
                  : null,
              child: const Text('Open app settings'),
            ),
          ],
        ),
      ),
    ),
  );
}

class GalleryRepositoryView extends ConsumerWidget {
  const GalleryRepositoryView({required this.filter, super.key});
  final GalleryFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Observe access directly as well: old AsyncData must not render during
    // a permission rebuild, even if this view is used outside the gate.
    if (!ref.watch(galleryPermissionProvider).canRead) {
      return const Center(child: Text('Photo access required'));
    }
    final provider = galleryControllerProvider(filter);
    return ref
        .watch(provider)
        .when(
          skipLoadingOnReload: false,
          skipLoadingOnRefresh: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Gallery unavailable'),
                OutlinedButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (page) => page.items.isEmpty
              ? const Center(child: Text('No photos'))
              : ListView.builder(
                  itemCount: page.items.length,
                  itemBuilder: (_, index) =>
                      _PhotoTile(media: page.items[index], index: index),
                ),
        );
  }
}

class _PhotoTile extends ConsumerWidget {
  const _PhotoTile({required this.media, required this.index});
  final MediaRef media;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thumbnail = ref.watch(galleryThumbnailProvider(media.id));
    // Do not show prior thumbnail bytes during a refreshed access revision.
    final bytes = thumbnail.isLoading || thumbnail.hasError
        ? null
        : thumbnail.asData?.value;
    return ListTile(
      leading: bytes == null
          ? const Icon(
              Icons.photo_outlined,
              semanticLabel: 'Preview unavailable',
            )
          : Image.memory(
              bytes,
              width: 64,
              height: 64,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
      title: Text('Photo ${index + 1}'),
      subtitle: Text(
        '${media.width ?? "?"} \u00d7 ${media.height ?? "?"} \u00b7 '
        'Size: ${media.bytes ?? "unknown"} \u00b7 '
        'Favorite: ${media.isFavorite == null
            ? "unknown"
            : media.isFavorite!
            ? "yes"
            : "no"}',
      ),
    );
  }
}
