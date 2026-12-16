import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/cleaning/presentation/widgets/trash_recovery_panel.dart';
import '../../features/gallery/domain/permission_state.dart';
import '../../features/gallery/gallery_permission_providers.dart';
import '../../l10n/gallery_localizations.dart';
import '../../shared/widgets/gallery_components.dart';
import '../theme.dart';

class GalleryPermissionScreen extends ConsumerWidget {
  const GalleryPermissionScreen({
    required this.onContinue,
    required this.onNotNow,
    this.onBack,
    super.key,
  });
  final VoidCallback onContinue;
  final VoidCallback onNotNow;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(galleryPermissionProvider);
    final controller = ref.read(galleryPermissionProvider.notifier);
    final l10n = GalleryLocalizations.of(context);
    final palette = GalleryPalette.of(context);
    final message = access.access?.supported == false
        ? l10n.permissionUnsupported
        : switch (access.permission) {
            PermissionState.authorized => l10n.permissionFull,
            PermissionState.limited => l10n.permissionLimited,
            PermissionState.denied => l10n.permissionDenied,
            PermissionState.restricted => l10n.permissionRestricted,
            PermissionState.loading => l10n.permissionChecking,
            PermissionState.unknown => l10n.permissionBody,
          };
    Widget privacy(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Icon(icon, color: palette['primary'], size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: onBack == null
          ? null
          : AppBar(
              leading: IconButton(
                onPressed: onBack,
                tooltip: l10n.commonBack,
                icon: const Icon(Icons.arrow_back),
              ),
              automaticallyImplyLeading: false,
            ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              GalleryLayout.inset,
              bounds.maxHeight > 640 ? 40 : 20,
              GalleryLayout.inset,
              24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  children: [
                    const TrashRecoveryPanel(),
                    ExcludeSemantics(
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: palette['primaryContainer'],
                          shape: BoxShape.circle,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.photo_outlined,
                              size: 48,
                              color: palette['primary'],
                            ),
                            Positioned(
                              right: 14,
                              bottom: 15,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: palette['surface'],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.lock_outline,
                                  size: 24,
                                  color: palette['primary'],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.permissionTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: palette['muted']),
                    ),
                    const SizedBox(height: 24),
                    privacy(
                      Icons.verified_user_outlined,
                      l10n.permissionPrivacy,
                    ),
                    privacy(Icons.lock_outline, l10n.permissionLocal),
                    privacy(Icons.shield_outlined, l10n.permissionNecessary),
                    const SizedBox(height: 28),
                    if (access.problem != null) ...[
                      GalleryNotice(
                        message: l10n.permissionActionError,
                        kind: GalleryNoticeKind.error,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (access.permission == PermissionState.loading)
                      GalleryLoadingIndicator(label: l10n.permissionChecking)
                    else if (access.canRead)
                      GalleryAction(
                        label: l10n.commonContinue,
                        onPressed: onContinue,
                      )
                    else if (access.access?.supported != false)
                      GalleryAction(
                        label: l10n.permissionAction,
                        onPressed: access.canRequest
                            ? controller.requestPermission
                            : null,
                        busy: access.actionInFlight,
                      ),
                    if (access.canManageSelectedPhotos) ...[
                      const SizedBox(height: 12),
                      GalleryAction(
                        label: l10n.permissionSelection,
                        onPressed: controller.manageSelectedPhotos,
                        kind: GalleryActionKind.secondary,
                      ),
                    ],
                    if (!access.canRead) ...[
                      SizedBox(height: GalleryLayout.controlGap),
                      TextButton(
                        onPressed: access.actionInFlight ? null : onNotNow,
                        child: Text(l10n.permissionNotNow),
                      ),
                    ],
                    SizedBox(height: GalleryLayout.controlGap),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: GalleryLayout.controlGap,
                      runSpacing: GalleryLayout.controlGap,
                      children: [
                        if (access.canOpenSettings)
                          TextButton(
                            onPressed: controller.openSettings,
                            child: Text(l10n.permissionSettings),
                          ),
                        TextButton(
                          onPressed: access.canRefresh
                              ? controller.refresh
                              : null,
                          child: Text(l10n.permissionRefresh),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
