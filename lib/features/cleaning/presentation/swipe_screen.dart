import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation/navigation_actions.dart';
import '../../../app/theme.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../../gallery/application/gallery_thumbnail_provider.dart';
import '../../gallery/domain/permission_state.dart';
import '../../gallery/gallery_permission_providers.dart';
import '../application/swipe_snapshot.dart';
import '../domain/cleaning_session.dart';
import '../domain/session_repository.dart';
import '../domain/swipe_decision.dart';
import 'widgets/photo_card.dart';

typedef SessionPhotoDecision =
    Future<bool> Function(SessionPosition position, SwipeDecision decision);

class SwipeScreen extends ConsumerWidget {
  const SwipeScreen({
    required this.sessionId,
    required this.onBack,
    this.onDecision,
    super.key,
  });
  final String sessionId;
  final VoidCallback onBack;
  // ENG-16 supplies persistence. Production deliberately has no fake callback.
  final SessionPhotoDecision? onDecision;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = GalleryLocalizations.of(context);
    final access = ref.watch(galleryPermissionProvider);
    final snapshot = ref.watch(swipeSnapshotProvider(sessionId));
    final problem = ref.watch(navigationActionsProvider);
    final children = <Widget>[];
    if (!access.canRead) {
      children.add(
        GalleryNotice(
          message: l10n.homeAccessLost,
          kind: GalleryNoticeKind.warning,
        ),
      );
    } else if (snapshot.isLoading) {
      children.addAll([
        GalleryLoadingIndicator(label: l10n.swipeLoading),
        Text(l10n.swipeLoading),
      ]);
    } else if (snapshot.hasError) {
      children.addAll([
        GalleryNotice(
          message: l10n.swipeLoadError,
          kind: GalleryNoticeKind.error,
        ),
        GalleryAction(
          label: l10n.commonRetry,
          onPressed: () => ref.invalidate(swipeSnapshotProvider(sessionId)),
        ),
      ]);
    } else {
      final value = snapshot.asData?.value;
      if (value == null) {
        children.add(Text(l10n.sessionUnavailableBody));
      } else if (![
        CleaningSessionStatus.active,
        CleaningSessionStatus.paused,
      ].contains(value.position.session.status)) {
        children.add(GalleryNotice(message: l10n.sessionReadOnly));
      } else if (value.position.total == 0) {
        children.add(Text(l10n.galleryEmpty));
      } else if (value.photo == null) {
        children.addAll([
          GalleryNotice(
            message: l10n.swipeMissing,
            kind: GalleryNoticeKind.warning,
          ),
          GalleryAction(
            label: l10n.commonRetry,
            onPressed: () => ref.invalidate(swipeSnapshotProvider(sessionId)),
            kind: GalleryActionKind.secondary,
          ),
        ]);
      } else {
        final photo = value.photo!;
        final ordinal = value.position.ordinal!;
        final availableWidth =
            (MediaQuery.sizeOf(context).width -
                    MediaQuery.paddingOf(context).horizontal)
                .clamp(0.0, 608.0);
        final request = (
          id: photo.id,
          size: galleryThumbnailSize(
            (availableWidth - GalleryLayout.inset * 2).clamp(1.0, 608.0),
            MediaQuery.devicePixelRatioOf(context),
          ),
        );
        final preview = ref.watch(sizedGalleryThumbnailProvider(request));
        children.addAll([
          Text(
            l10n.sessionProgress(ordinal + 1, value.position.total),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            value.position.session.filter.albumId == null
                ? l10n.filterAllPhotos
                : l10n.homeSelectedAlbum,
          ),
          if (access.permission == PermissionState.limited)
            GalleryNotice(message: l10n.permissionLimited),
          if (photo.isFavorite == true)
            GalleryNotice(
              message: l10n.favoriteExplanation,
              kind: GalleryNoticeKind.protected,
            )
          else if (photo.isFavorite == null)
            GalleryNotice(
              message: l10n.swipeFavoriteUnknown,
              kind: GalleryNoticeKind.warning,
            ),
          if (onDecision == null)
            GalleryNotice(message: l10n.swipeDecisionUnavailable),
          PhotoCard(
            identity: (value, access.revision),
            bytes: preview.isLoading || preview.hasError
                ? null
                : preview.asData?.value,
            loading: preview.isLoading,
            candidateAllowed: photo.isFavorite == false,
            aspectRatio:
                photo.width != null && photo.height != null && photo.height! > 0
                ? photo.width! / photo.height!
                : 1,
            onRetry: () {
              final currentAccess = ref.read(galleryPermissionProvider);
              if (!currentAccess.canRead ||
                  currentAccess.revision != access.revision) {
                return;
              }
              ref.read(thumbnailLoaderProvider).evictCached(request);
              ref.invalidate(sizedGalleryThumbnailProvider(request));
            },
            onDecision: onDecision == null
                ? null
                : (decision) => onDecision!(value.position, decision),
          ),
          Text(l10n.candidateHelp),
          GalleryAction(
            label: l10n.swpAction3,
            onPressed: null,
            disabledReason: l10n.swipeUndoUnavailable,
            kind: GalleryActionKind.secondary,
          ),
          GalleryAction(
            label: l10n.reviewTitle,
            onPressed: null,
            disabledReason: l10n.swipeReviewUnavailable,
            kind: GalleryActionKind.secondary,
          ),
        ]);
      }
    }
    if (problem == NavigationProblem.pauseFailed) {
      children.add(
        GalleryNotice(
          message: l10n.navigationPauseFailed,
          kind: GalleryNoticeKind.error,
        ),
      );
    }
    children.add(
      GalleryAction(
        label: l10n.goHome,
        onPressed: onBack,
        kind: GalleryActionKind.secondary,
      ),
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: l10n.commonBack,
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(l10n.sessionTitle),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 608),
              child: ListView.separated(
                padding: EdgeInsets.all(GalleryLayout.inset),
                itemCount: children.length,
                separatorBuilder: (_, _) => SizedBox(height: GalleryLayout.gap),
                itemBuilder: (_, i) => children[i],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
