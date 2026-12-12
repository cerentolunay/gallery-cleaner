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
      const TrashRecoveryPanel(),
      Text(l10n.homeIntro, style: Theme.of(context).textTheme.titleLarge),
      if (!access.canRead) ...[
        GalleryNotice(
          message: l10n.homeAccessLost,
          kind: GalleryNoticeKind.warning,
        ),
        action(l10n.permissionTitle, onPermission),
      ] else ...[
        if (access.permission == PermissionState.limited) ...[
          GalleryNotice(message: l10n.permissionLimited),
          action(l10n.permissionSelection, onPermission, secondary: true),
        ],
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
          _card(context, position, blocked)
        else
          Text(hint.id == null ? l10n.homeReady : l10n.homeSessionMissing),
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
        action(
          l10n.homeStart,
          busy || loading || hint.failed || blocked ? null : onStart,
        ),
        if (onResumeSaved != null)
          SavedSessionsSection(
            onResume: onResumeSaved!,
            excludeId: hint.id,
            disabled: busy || loading || hint.failed || blocked,
          ),
        if (problem != null)
          GalleryNotice(
            message: problem == NavigationProblem.pauseFailed
                ? l10n.navigationPauseFailed
                : l10n.navigationResumeFailed,
            kind: GalleryNoticeKind.error,
          ),
      ],
      action(l10n.homeHistory, onHistory, secondary: true),
      action(l10n.homeSettings, onSettings, secondary: true),
    ];
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(l10n.homeTitle),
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

  Widget _card(BuildContext context, SessionPosition position, bool blocked) {
    final l10n = GalleryLocalizations.of(context);
    final session = position.session;
    final readOnly =
        blocked ||
        switch (session.status) {
          CleaningSessionStatus.active ||
          CleaningSessionStatus.paused ||
          CleaningSessionStatus.review => false,
          _ => true,
        };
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
      actionLabel: readOnly ? l10n.homeViewSession : l10n.sessionResume,
      onPressed: busy
          ? null
          : () => readOnly ? onReadOnly(session.id) : onResume(session.id),
      busy: busy,
    );
  }
}
