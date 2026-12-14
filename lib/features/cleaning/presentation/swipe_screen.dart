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
import '../application/swipe_controller.dart';
import '../domain/cleaning_session.dart';
import '../domain/session_repository.dart';
import '../domain/swipe_decision.dart';
import 'widgets/photo_card.dart';
import 'widgets/undo_action.dart';
import '../trash_recovery_providers.dart';
import 'widgets/trash_recovery_panel.dart';

typedef SessionPhotoDecision =
    Future<bool> Function(SessionPosition position, SwipeDecision decision);

class SwipeScreen extends ConsumerStatefulWidget {
  const SwipeScreen({
    required this.sessionId,
    required this.onBack,
    this.onDecision,
    this.onReview,
    super.key,
  });
  final String sessionId;
  final VoidCallback onBack;
  // Optional isolated presentation-test callback; production uses the controller.
  final SessionPhotoDecision? onDecision;
  final void Function(CleaningSession)? onReview;

  @override
  ConsumerState<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends ConsumerState<SwipeScreen> {
  bool _pending = false;
  bool _reviewFailed = false;
  DecisionKey? _accepted;
  DecisionKey? _failedFor;

  Future<bool> _decide(SessionPosition position, SwipeDecision decision) async {
    final key = decisionKey(position);
    if (_pending || key == null || _accepted == key) return false;
    setState(() {
      _pending = true;
      _failedFor = null;
    });
    var saved = false;
    try {
      saved =
          await (widget.onDecision?.call(position, decision) ??
              ref
                  .read(swipeControllerProvider.notifier)
                  .decide(position, decision));
      return saved;
    } catch (_) {
      return false;
    } finally {
      if (mounted) {
        setState(() {
          _pending = false;
          if (saved) _accepted = key;
          _failedFor = saved ? null : key;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionId = widget.sessionId;
    final write = ref.watch(swipeControllerProvider);
    final recovery = ref.watch(trashRecoveryControllerProvider);
    final busy = _pending || write.busy;
    final onBack = busy ? null : widget.onBack;
    final l10n = GalleryLocalizations.of(context);
    final access = ref.watch(galleryPermissionProvider);
    final snapshotSource = swipeSnapshotProvider(sessionId);
    ref.listen(snapshotSource, (previous, next) {
      final session = next.asData?.value?.position.session;
      if (session?.status == CleaningSessionStatus.review &&
          previous?.asData?.value?.position.session.status !=
              CleaningSessionStatus.review &&
          ref.read(galleryPermissionProvider).canRead) {
        widget.onReview?.call(session!);
      }
    });
    final snapshot = ref.watch(snapshotSource);
    final problem = ref.watch(navigationActionsProvider);
    final children = <Widget>[const TrashRecoveryPanel()];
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
      } else if (value.position.session.status ==
          CleaningSessionStatus.review) {
        children.add(GalleryNotice(message: l10n.homeReview));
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
          GalleryAction(
            label: l10n.savedSessionSkip,
            onPressed:
                busy || write.trashInDoubt || recovery.busy || recovery.blocked
                ? null
                : () async {
                    await ref
                        .read(swipeControllerProvider.notifier)
                        .resumeSaved(sessionId, missing: value.position);
                  },
          ),
          if (write.failure != null)
            GalleryNotice(
              message: l10n.savedSessionResumeFailed,
              kind: GalleryNoticeKind.error,
              announce: true,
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
        final index = ordinal + 1;
        final total = value.position.total;
        children.addAll([
          Text(
            '$index/$total',
            semanticsLabel: l10n.sessionProgress(index, total),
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

          PhotoCard(
            identity: (
              sessionId,
              photo.id,
              value.position.session.revision,
              access.revision,
            ),
            enabled:
                !busy &&
                !write.trashInDoubt &&
                !recovery.busy &&
                !recovery.blocked &&
                write.retry == null &&
                write.undoRetry == null &&
                write.reviewRetry == null &&
                value.position.session.status == CleaningSessionStatus.active &&
                _accepted != decisionKey(value.position) &&
                write.committed != decisionKey(value.position),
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
            onDecision: (decision) => _decide(value.position, decision),
          ),
          if (_failedFor == decisionKey(value.position) && write.retry == null)
            GalleryNotice(
              message: l10n.swipeDecisionError,
              kind: GalleryNoticeKind.error,
              announce: true,
            ),
          Text(l10n.swipeGestureHelp),
        ]);
      }
    }
    final currentSession = snapshot.asData?.value?.position.session;
    if (currentSession != null &&
        [
          CleaningSessionStatus.active,
          CleaningSessionStatus.paused,
          CleaningSessionStatus.review,
        ].contains(currentSession.status)) {
      children.add(
        GalleryAction(
          label: l10n.reviewTitle,
          kind: GalleryActionKind.secondary,
          onPressed:
              busy ||
                  write.unresolved ||
                  recovery.busy ||
                  recovery.blocked ||
                  !access.canRead ||
                  widget.onReview == null
              ? null
              : () async {
                  final revision = ref.read(galleryPermissionProvider).revision;
                  final session = await ref
                      .read(swipeControllerProvider.notifier)
                      .openReview(sessionId);
                  if (!mounted) return;
                  final permission = ref.read(galleryPermissionProvider);
                  if (session != null &&
                      permission.canRead &&
                      permission.revision == revision) {
                    widget.onReview?.call(session);
                  } else {
                    setState(() => _reviewFailed = true);
                  }
                },
        ),
      );
    }
    if (_reviewFailed) {
      children.add(
        GalleryNotice(
          message: l10n.reviewError,
          kind: GalleryNoticeKind.error,
          announce: true,
        ),
      );
    }
    if (write.retry != null && access.canRead) {
      children.addAll([
        GalleryNotice(
          message: l10n.swipeUnconfirmed,
          announce: true,
          kind: GalleryNoticeKind.error,
        ),
        GalleryAction(
          label: l10n.commonRetry,
          onPressed: busy
              ? null
              : () => ref.read(swipeControllerProvider.notifier).retry(),
        ),
      ]);
    }
    if (busy && !write.undoing) {
      children.add(GalleryNotice(message: l10n.swipeSaving, announce: true));
    }
    if (write.trashInDoubt) {
      children.add(
        GalleryNotice(
          message: l10n.trashUncertain,
          kind: GalleryNoticeKind.warning,
          announce: true,
        ),
      );
    }
    if (problem == NavigationProblem.pauseFailed) {
      children.add(
        GalleryNotice(
          message: l10n.navigationPauseFailed,
          kind: GalleryNoticeKind.error,
        ),
      );
    }
    return UndoAction(
      sessionId: sessionId,
      disabled: _pending,
      builder: (undo, undoFeedback) {
        final content = [...undoFeedback, ...children];
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) onBack?.call();
          },
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: IconButton(
                tooltip: l10n.goHome,
                onPressed: onBack,
                icon: const Icon(Icons.home_outlined),
              ),
              title: Text(l10n.sessionTitle),
              actions: [undo],
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 608),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(GalleryLayout.inset),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < content.length; i++) ...[
                          if (i > 0) SizedBox(height: GalleryLayout.gap),
                          content[i],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
