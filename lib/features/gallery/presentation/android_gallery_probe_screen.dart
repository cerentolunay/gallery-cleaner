import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/gallery_probe_source.dart';
import '../domain/permission_state.dart';
import '../gallery_probe_providers.dart';

class AndroidGalleryProbeScreen extends ConsumerStatefulWidget {
  const AndroidGalleryProbeScreen({super.key});

  @override
  ConsumerState<AndroidGalleryProbeScreen> createState() =>
      _AndroidGalleryProbeScreenState();
}

class _AndroidGalleryProbeScreenState
    extends ConsumerState<AndroidGalleryProbeScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.resumed) {
      // Discard cached data and stale in-flight requests. Never request a
      // permission automatically when returning from Android settings.
      ref.invalidate(galleryProbeProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(galleryProbeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('ENG-05 Android gallery probe')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Read-only test: only the ENG-05 fixture album is displayed. '
              'No original files or deletion operations.',
            ),
            const SizedBox(height: 16),
            snapshot.when(
              skipLoadingOnRefresh: false,
              data: _buildSnapshot,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Text('Gallery unavailable. Retry safely.'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: snapshot.isLoading
                  ? null
                  : () => ref
                        .read(galleryProbeProvider.notifier)
                        .reload(requestPermission: true),
              child: const Text('Request photo access'),
            ),
            OutlinedButton(
              onPressed: snapshot.isLoading
                  ? null
                  : () => ref.read(galleryProbeProvider.notifier).reload(),
              child: const Text('Refresh permission and fixtures'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSnapshot(GalleryProbeSnapshot snapshot) {
    final allowed =
        snapshot.permission == PermissionState.authorized ||
        snapshot.permission == PermissionState.limited;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Permission: ${snapshot.permission.name}'),
        if (!allowed)
          const Text('Photo access is not granted. No photos loaded.')
        else ...[
          Text('Accessible fixtures: ${snapshot.photos.length}'),
          if (snapshot.permission == PermissionState.limited)
            const Text('Limited access: only selected photos are available.'),
          if (snapshot.photos.isEmpty)
            const Text(
              'No accessible ENG-05 fixtures. This is not access denial.',
            ),
          for (final photo in snapshot.photos)
            ListTile(
              leading: photo.thumbnail == null
                  ? const Icon(Icons.broken_image_outlined)
                  : Image.memory(
                      photo.thumbnail!,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      gaplessPlayback: false,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
              title: Text(photo.fixtureId),
            ),
        ],
      ],
    );
  }
}
