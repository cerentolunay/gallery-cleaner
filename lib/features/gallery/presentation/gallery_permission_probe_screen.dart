import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/gallery_permission_controller.dart';
import '../domain/permission_state.dart';
import '../gallery_permission_providers.dart';
import 'gallery_permission_gate.dart';

/// Temporary ENG-08 verification harness, not the approved product screen.
class GalleryPermissionProbeScreen extends ConsumerWidget {
  const GalleryPermissionProbeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(galleryPermissionProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('ENG-08 permission probe')),
      body: SafeArea(
        // The observer must be mounted even when a large-text ListView
        // would leave the permission-dependent content outside the viewport.
        child: GalleryPermissionGate(
          accessibleBuilder: (_, state) =>
              _content(state, controller, accessible: true),
          blockedBuilder: (_, state) => _content(state, controller),
        ),
      ),
    );
  }

  Widget _content(
    GalleryPermissionViewState state,
    GalleryPermissionController controller, {
    bool accessible = false,
  }) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'Permission-only test. No media listing, file reads, '
        'thumbnails, or deletion. Picker selection: generated fixtures only.',
      ),
      Text('Permission: ${state.permission.name}'),
      Text('Foreground: ${state.foreground}'),
      Text('Action in flight: ${state.actionInFlight}'),
      if (state.access?.supported == false)
        const Text('Photo permission testing is unavailable on this platform.'),
      if (state.problem != null)
        Text('Permission operation unavailable: ${state.problem!.name}'),
      if (accessible) ...[
        const Text('Synthetic access marker'),
        Text(
          state.permission == PermissionState.limited
              ? 'Limited access: selected photos only.'
              : 'Full photo permission granted.',
        ),
      ] else
        const Text('Access gate closed. No media shown.'),
      FilledButton(
        onPressed: state.canRequest ? controller.requestPermission : null,
        child: const Text('Request photo access'),
      ),
      OutlinedButton(
        onPressed: state.canOpenSettings ? controller.openSettings : null,
        child: const Text('Open app settings'),
      ),
      OutlinedButton(
        onPressed: state.canManageSelectedPhotos
            ? controller.manageSelectedPhotos
            : null,
        child: const Text('Manage selected photos'),
      ),
      OutlinedButton(
        onPressed: state.canRefresh ? controller.refresh : null,
        child: const Text('Refresh permission'),
      ),
    ],
  );
}
