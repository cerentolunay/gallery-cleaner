import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation/app_routes.dart';
import '../../../app/navigation/launch_controller.dart';
import '../../../app/navigation/navigation_actions.dart';
import '../../../app/theme.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../../cleaning/domain/cleaning_session.dart';
import '../../cleaning/domain/session_repository.dart';
import '../../cleaning/trash_recovery_providers.dart';
import '../../cleaning/presentation/widgets/trash_recovery_panel.dart';
import '../../cleaning/presentation/widgets/saved_sessions_section.dart';
import '../../gallery/domain/permission_state.dart';
import '../../gallery/gallery_permission_providers.dart';
import '../application/home_overview.dart';

enum _HomeItem { startReview, history, settings, selection, saved }

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    required this.onStart,
    required this.onHistory,
    required this.onSettings,
    required this.onPermission,
    required this.onResume,
    required this.onReadOnly,
    this.onResumeSaved,
    this.busy = false,
    super.key,
  });
  final VoidCallback onStart;
  final VoidCallback onHistory;
  final VoidCallback onSettings;
  final VoidCallback onPermission;
  final ValueChanged<String> onResume;
  final ValueChanged<String> onReadOnly;
  final ValueChanged<String>? onResumeSaved;
  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = GalleryLocalizations.of(context);
    final access = ref.watch(galleryPermissionProvider);
    final hint = ref.watch(homeSessionHintProvider);
    final overview = ref.watch(homeOverviewProvider);
    final problem = ref.watch(navigationActionsProvider);
    final loading = hint.loading || overview.isLoading;
    // Never render an AsyncValue's old data during refresh or access changes.
    final position =
        access.canRead && !loading && !hint.failed && !overview.hasError
        ? overview.asData?.value
        : null;
    final recovery = ref.watch(trashRecoveryControllerProvider);
    final blocked =
        hint.blocked ||
        blocksEditing(position?.session) ||
        recovery.busy ||
        recovery.blocked;
    final canResume =
        !blocked &&
        switch (position?.session.status) {
          CleaningSessionStatus.active ||
          CleaningSessionStatus.paused ||
          CleaningSessionStatus.review => true,
          _ => false,
        };
    final start = busy || loading || hint.failed || blocked ? null : onStart;
    final finishedPhotoList =
        canResume &&
        position?.session.status == CleaningSessionStatus.review &&
        position?.session.cursor == null;
    Widget action(
      String label,
      VoidCallback? callback, {
      bool secondary = false,
    }) => GalleryAction(
      label: label,
      onPressed: callback,
      kind: secondary ? GalleryActionKind.secondary : GalleryActionKind.primary,
    );
    final children = <Widget>[
      if (recovery.busy || (recovery.checked && recovery.blocked))
        const TrashRecoveryPanel(),
      if (!access.canRead) ...[
        GalleryNotice(
          message: l10n.homeAccessLost,
          kind: GalleryNoticeKind.warning,
        ),
        action(l10n.permissionTitle, onPermission),
      ] else ...[
        if (loading)
          Column(
            children: [
              GalleryLoadingIndicator(label: l10n.homeLoading),
              SizedBox(height: GalleryLayout.controlGap),
              ExcludeSemantics(child: Text(l10n.homeLoading)),
            ],
          )
        else if (hint.failed || overview.hasError) ...[
          GalleryNotice(
            message: l10n.homeLoadError,
            kind: GalleryNoticeKind.error,
          ),
          action(l10n.commonRetry, () {
            if (hint.failed) {
              ref.read(launchControllerProvider.notifier).retry();
            }
            ref.invalidate(homeOverviewProvider);
          }, secondary: true),
        ] else if (position != null)
          _card(context, position, canResume: canResume)
        else if (hint.id != null)
          Text(l10n.homeSessionMissing),
        if (blocked)
          GalleryNotice(
            message: l10n.recoveryReadOnly,
            kind: GalleryNoticeKind.warning,
          ),
        if (position == null && hint.id != null && blocked && !loading)
          action(
            l10n.homeViewSession,
            () => onReadOnly(hint.id!),
            secondary: true,
          ),
        if (hint.id == null &&
            start != null &&
            position == null &&
            !overview.hasError)
          Card(
            color: GalleryPalette.of(context)['surfaceAlt'],
            child: Padding(
              padding: EdgeInsets.all(GalleryLayout.inset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    color: GalleryPalette.of(context)['primary'],
                  ),
                  SizedBox(height: GalleryLayout.controlGap),
                  Text(
                    l10n.homeReady,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  SizedBox(height: GalleryLayout.gap),
                  action(l10n.homeStart, start),
                ],
              ),
            ),
          )
        else if (!canResume)
          action(l10n.homeStart, start),
        if (access.permission == PermissionState.limited)
          Text(
            l10n.permissionLimited,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (problem != null)
          GalleryNotice(
            message: problem == NavigationProblem.pauseFailed
                ? l10n.navigationPauseFailed
                : l10n.navigationResumeFailed,
            kind: GalleryNoticeKind.error,
          ),
      ],
    ];
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(l10n.homeTitle),
        actions: [
          PopupMenuButton<_HomeItem>(
            key: const ValueKey('home-menu'),
            onSelected: (item) {
              switch (item) {
                case _HomeItem.startReview:
                  final current = ref.read(homeOverviewProvider);
                  final session = current.asData?.value?.session;
                  final latestRecovery = ref.read(
                    trashRecoveryControllerProvider,
                  );
                  if (!busy &&
                      !current.isLoading &&
                      ref.read(galleryPermissionProvider).canRead &&
                      !ref.read(homeSessionHintProvider).blocked &&
                      !latestRecovery.busy &&
                      !latestRecovery.blocked &&
                      session?.status == CleaningSessionStatus.review &&
                      session?.cursor == null) {
                    onStart();
                  }
                case _HomeItem.history:
                  onHistory();
                case _HomeItem.settings:
                  onSettings();
                case _HomeItem.selection:
                  onPermission();
                case _HomeItem.saved:
                  final resume = onResumeSaved;
                  if (resume == null) return;
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (sheetContext) => FractionallySizedBox(
                      heightFactor: .85,
                      child: ListView(
                        padding: EdgeInsets.all(GalleryLayout.inset),
                        children: [
                          SavedSessionsSection(
                            onResume: (id) {
                              Navigator.of(sheetContext).pop();
                              resume(id);
                            },
                            excludeId: hint.id,
                            disabled: busy || loading || hint.failed || blocked,
                          ),
                        ],
                      ),
                    ),
                  );
              }
            },
            itemBuilder: (_) => [
              if (finishedPhotoList)
                PopupMenuItem(
                  enabled: start != null,
                  value: _HomeItem.startReview,
                  child: Text(l10n.homeStart),
                ),
              PopupMenuItem(
                value: _HomeItem.history,
                child: Text(l10n.homeHistory),
              ),
              PopupMenuItem(
                value: _HomeItem.settings,
                child: Text(l10n.homeSettings),
              ),
              if (access.permission == PermissionState.limited)
                PopupMenuItem(
                  value: _HomeItem.selection,
                  child: Text(l10n.permissionSelection),
                ),
              if (access.canRead && onResumeSaved != null)
                PopupMenuItem(
                  value: _HomeItem.saved,
                  child: Text(l10n.savedSessionsTitle),
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            // HOM handoff: a single column, at most 608 logical pixels on tablets.
            constraints: const BoxConstraints(maxWidth: 608),
            child: ListView.separated(
              padding: EdgeInsets.all(GalleryLayout.inset),
              itemCount: children.length,
              separatorBuilder: (_, _) => SizedBox(height: GalleryLayout.gap),
              itemBuilder: (_, index) => children[index],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    SessionPosition position, {
    required bool canResume,
  }) {
    final l10n = GalleryLocalizations.of(context);
    final session = position.session;
    final title = switch (session.status) {
      CleaningSessionStatus.active => l10n.homeActive,
      CleaningSessionStatus.paused => l10n.homePaused,
      CleaningSessionStatus.review => l10n.homeReview,
      CleaningSessionStatus.executing ||
      CleaningSessionStatus.recoveryRequired => l10n.homePending,
      _ => l10n.homePrevious,
    };
    final ordinal = position.ordinal;
    final item = ordinal != null && ordinal >= 0 && ordinal < position.total
        ? l10n.homePosition(ordinal + 1, position.total)
        : l10n.homePositionUnknown;
    return GallerySessionCard(
      title: title,
      description: [
        session.filter.albumId == null
            ? l10n.filterAllPhotos
            : l10n.homeSelectedAlbum,
        l10n.homePhotoCount(position.total),
        item,
        l10n.homeSaved,
      ].join('\n'),
      actionLabel: canResume ? l10n.sessionResume : l10n.homeViewSession,
      onPressed: busy
          ? null
          : () => canResume ? onResume(session.id) : onReadOnly(session.id),
      busy: busy,
      featured: canResume,
    );
  }
}
