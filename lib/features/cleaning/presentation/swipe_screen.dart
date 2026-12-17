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
import 'widgets/photo_file_size.dart';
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
  bool _cardActive = false;
  bool _openingReview = false;
  bool _reviewFailed = false;
  (String, int)? _reviewNotifiedFor;
  DecisionKey? _accepted;
  DecisionKey? _failedFor;

  void _notifyReview(CleaningSession session) {
    final key = (session.id, session.revision);
    if (!mounted || widget.onReview == null || _reviewNotifiedFor == key) {
      return;
    }
    _reviewNotifiedFor = key;
    widget.onReview!.call(session);
  }

  Future<void> _openReview() async {
    final write = ref.read(swipeControllerProvider);
    final recovery = ref.read(trashRecoveryControllerProvider);
    final access = ref.read(galleryPermissionProvider);
    if (_openingReview ||
        _pending ||
        _cardActive ||
        write.busy ||
        write.unresolved ||
        recovery.busy ||
        recovery.blocked ||
        !access.canRead ||
        widget.onReview == null) {
      return;
    }
    final sessionId = widget.sessionId;
    setState(() {
      _openingReview = true;
      _reviewFailed = false;
    });
    try {
      final session = await ref
          .read(swipeControllerProvider.notifier)
          .openReview(sessionId);
      if (!mounted || widget.sessionId != sessionId) return;
      final permission = ref.read(galleryPermissionProvider);
      if (session != null &&
          permission.canRead &&
          permission.revision == access.revision) {
        _notifyReview(session);
      } else {
        setState(() => _reviewFailed = true);
      }
    } finally {
      if (mounted) setState(() => _openingReview = false);
    }
  }

  void _exitPhoto(SwipeSnapshot expected, int permissionRevision) {
    if (!mounted) return;
    final access = ref.read(galleryPermissionProvider);
    final write = ref.read(swipeControllerProvider);
    final recovery = ref.read(trashRecoveryControllerProvider);
    final snapshot = ref.read(swipeSnapshotProvider(widget.sessionId));
    if (_pending ||
        _openingReview ||
        write.busy ||
        write.unresolved ||
        recovery.busy ||
        recovery.blocked ||
        !access.canRead ||
        access.revision != permissionRevision ||
        snapshot.isLoading ||
        snapshot.hasError ||
        !identical(snapshot.asData?.value, expected)) {
      return;
    }
    widget.onBack();
  }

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
  Widget build(BuildContext context) => Theme(
    data: GalleryTheme.dark,
    child: Consumer(
      builder: (context, ref, _) {
        final snapshot = ref.watch(swipeSnapshotProvider(widget.sessionId));
        final value = snapshot.asData?.value;
        final hasPhoto =
            ref.watch(galleryPermissionProvider).canRead &&
            !snapshot.isLoading &&
            !snapshot.hasError &&
            value?.photo != null &&
            value!.position.total > 0 &&
            [
              CleaningSessionStatus.active,
              CleaningSessionStatus.paused,
            ].contains(value.position.session.status);
        return UndoAction(
          sessionId: widget.sessionId,
          disabled: _pending || _cardActive || _openingReview,
          labeled: hasPhoto,
          builder: (undo, feedback) => Consumer(
            builder: (context, ref, _) =>
                _screen(context, ref, undo, feedback, hasPhoto),
          ),
        );
      },
    ),
  );

  Widget _screen(
    BuildContext context,
    WidgetRef ref,
    Widget undo,
    List<Widget> undoFeedback,
    bool hasPhoto,
  ) {
    final sessionId = widget.sessionId;
    final write = ref.watch(swipeControllerProvider);
    final recovery = ref.watch(trashRecoveryControllerProvider);
    final busy = _pending || _cardActive || _openingReview || write.busy;
    final onBack = busy ? null : widget.onBack;
    final l10n = GalleryLocalizations.of(context);
    final access = ref.watch(galleryPermissionProvider);
    final snapshotSource = swipeSnapshotProvider(sessionId);
    ref.listen(snapshotSource, (previous, next) {
      // A scope refresh can dispose the card while its animation is settling.
      // Persistence keeps its own single-flight lock; do not retain a visual
      // animation lock after the corresponding card has disappeared.
      if (_cardActive &&
          (next.isLoading ||
              next.hasError ||
              next.asData?.value?.photo == null)) {
        setState(() => _cardActive = false);
      }
      final session = next.asData?.value?.position.session;
      if (!_openingReview &&
          session?.status == CleaningSessionStatus.review &&
          previous?.asData?.value?.position.session.status !=
              CleaningSessionStatus.review &&
          ref.read(galleryPermissionProvider).canRead) {
        _notifyReview(session!);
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
          if (photo.capturedAt != null || photo.bytes != null)
            Wrap(
              spacing: 16,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                if (photo.capturedAt != null)
                  Text(l10n.photoCaptureDate(photo.capturedAt!.toLocal())),
                if (photo.bytes != null)
                  Text(
                    l10n.photoSizeEstimate(
                      photoFileSize(photo.bytes!, l10n.localeName),
                    ),
                  ),
              ],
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
            height:
                (MediaQuery.sizeOf(context).height -
                        MediaQuery.paddingOf(context).vertical -
                        352)
                    .clamp(240.0, 760.0),
            centerAction: undo,
            onActivityChanged: (active) {
              if (mounted && _cardActive != active) {
                setState(() => _cardActive = active);
              }
            },
            enabled:
                !_pending &&
                !_openingReview &&
                !write.busy &&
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
            onExit: () => _exitPhoto(value, access.revision),
          ),
          if (_failedFor == decisionKey(value.position) && write.retry == null)
            GalleryNotice(
              message: l10n.swipeDecisionError,
              kind: GalleryNoticeKind.error,
              announce: true,
            ),
        ]);
      }
    }
    final currentSession = snapshot.asData?.value?.position.session;
    Widget? reviewAction;
    if (access.canRead &&
        currentSession != null &&
        [
          CleaningSessionStatus.active,
          CleaningSessionStatus.paused,
          CleaningSessionStatus.review,
        ].contains(currentSession.status)) {
      reviewAction = GalleryAction(
        key: const ValueKey('swipe-review-action'),
        label: l10n.swipeReviewAction,
        onPressed:
            busy ||
                write.unresolved ||
                recovery.busy ||
                recovery.blocked ||
                !access.canRead ||
                widget.onReview == null
            ? null
            : _openReview,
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
    final content = [...undoFeedback, ...children];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack?.call();
      },
      child: Scaffold(
        backgroundColor: GalleryPalette.of(context)['photoBackdrop'],
        appBar: AppBar(
          backgroundColor: GalleryPalette.of(context)['photoBackdrop'],
          foregroundColor: GalleryPalette.of(context)['photoForeground'],
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: l10n.goHome,
            onPressed: onBack,
            icon: const Icon(Icons.close),
          ),
          title: snapshot.asData?.value?.position.ordinal == null
              ? Text(l10n.sessionTitle)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${snapshot.asData!.value!.position.ordinal! + 1}/${snapshot.asData!.value!.position.total}',
                      semanticsLabel: l10n.sessionProgress(
                        snapshot.asData!.value!.position.ordinal! + 1,
                        snapshot.asData!.value!.position.total,
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: snapshot.asData!.value!.position.total == 0
                          ? 0
                          : snapshot.asData!.value!.position.ordinal! /
                                snapshot.asData!.value!.position.total,
                      minHeight: 3,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ),
          centerTitle: true,
          actions: [if (!hasPhoto) undo],
        ),
        bottomNavigationBar: reviewAction == null
            ? null
            : SafeArea(
                top: false,
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 608),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        GalleryLayout.inset,
                        8,
                        GalleryLayout.inset,
                        12,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [reviewAction],
                      ),
                    ),
                  ),
                ),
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
  }
}
