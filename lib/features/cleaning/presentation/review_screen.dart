import '../trash_execution_providers.dart';
import '../trash_recovery_providers.dart';
import '../domain/trash_operation_repository.dart';
import 'widgets/trash_recovery_panel.dart';
import 'widgets/review_photo_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/result.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../../gallery/application/gallery_read_scope.dart';
import '../../gallery/domain/permission_state.dart';
import '../../gallery/gallery_permission_providers.dart';
import '../application/review_controller.dart';
import '../application/swipe_controller.dart';
import '../domain/cleaning_session.dart';
import '../domain/review_repository.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({
    required this.sessionId,
    required this.onBack,
    required this.onCleared,
    required this.onExit,
    this.onSnapshot,
    super.key,
  });
  final String sessionId;
  final void Function(CleaningSession) onBack;
  final VoidCallback onCleared;

  /// Leave the saved review without clearing candidates or resuming the cursor.
  final VoidCallback onExit;
  // Only isolated tests supply a fake continuation. Production has no gateway.
  final void Function(ReviewSelection)? onSnapshot;
  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  int? _after, _revision;
  final _previous = <int?>[];
  bool _preparing = false,
      _previewOpen = false,
      _confirming = false,
      _problem = false;
  final _scroll = ScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _reset() {
    _after = null;
    _revision = null;
    _previous.clear();
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _back() async {
    final state = ref.read(swipeControllerProvider);
    if (_preparing ||
        _previewOpen ||
        _confirming ||
        state.busy ||
        state.retry != null ||
        state.undoRetry != null ||
        state.reviewRetry != null) {
      return;
    }
    final revision = ref.read(galleryPermissionProvider).revision;
    final session = await ref
        .read(swipeControllerProvider.notifier)
        .leaveReview(widget.sessionId);
    if (!mounted) return;
    final access = ref.read(galleryPermissionProvider);
    if (session != null && access.canRead && access.revision == revision) {
      widget.onBack(session);
    } else {
      setState(() => _problem = true);
    }
  }

  Future<void> _saveClear(Future<bool> Function() save) async {
    final id = widget.sessionId;
    final revision = ref.read(galleryPermissionProvider).revision;
    final saved = await save();
    if (!mounted || !saved || widget.sessionId != id) return;
    final access = ref.read(galleryPermissionProvider);
    if (access.canRead && access.revision == revision) widget.onCleared();
  }

  Future<void> _clear(ReviewPage page) async {
    final state = ref.read(swipeControllerProvider);
    if (_preparing ||
        _previewOpen ||
        _confirming ||
        state.busy ||
        state.unresolved) {
      return;
    }
    final access = ref.read(galleryPermissionProvider);
    final epoch = ref.read(reviewEpochProvider);
    setState(() {
      _confirming = true;
      _problem = false;
    });
    try {
      final accepted = await showDialog<bool>(
        context: context,
        animationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (dialog) {
          final l = GalleryLocalizations.of(dialog);
          return GalleryConfirmation(
            title: l.reviewClearTitle,
            message: l.reviewClearBody,
            confirmLabel: l.reviewClearConfirm,
            onConfirm: () => Navigator.pop(dialog, true),
            onCancel: () => Navigator.pop(dialog, false),
          );
        },
      );
      if (!mounted || accepted != true) return;
      final currentAccess = ref.read(galleryPermissionProvider);
      if (!currentAccess.canRead ||
          access.revision != currentAccess.revision ||
          epoch != ref.read(reviewEpochProvider)) {
        setState(() => _problem = true);
        return;
      }
      await _saveClear(
        () => ref.read(swipeControllerProvider.notifier).editReview(page),
      );
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  Future<void> _prepare(ReviewPage page) async {
    if ((widget.onSnapshot == null &&
            !ref.read(trashExecutionEnabledProvider)) ||
        _preparing ||
        _previewOpen ||
        _confirming ||
        ref.read(swipeControllerProvider).busy ||
        ref.read(swipeControllerProvider).unresolved) {
      return;
    }
    setState(() {
      _preparing = true;
      _problem = false;
    });
    final access = ref.read(galleryPermissionProvider);
    final scope = ref.read(galleryReadScopeProvider);
    final epoch = ref.read(reviewEpochProvider);
    bool current() =>
        mounted &&
        ref.read(galleryPermissionProvider).canRead &&
        access.revision == ref.read(galleryPermissionProvider).revision &&
        identical(scope, ref.read(galleryReadScopeProvider)) &&
        epoch == ref.read(reviewEpochProvider) &&
        !ref.read(swipeControllerProvider).busy &&
        !ref.read(swipeControllerProvider).unresolved;
    try {
      final result = await ref
          .read(reviewControllerProvider)
          .prepare(page.sessionId, page.revision);
      if (!mounted || !current()) return;
      if (result is! Success<ReviewSelection>) {
        setState(() => _problem = true);
        return;
      }
      final selection = result.value;
      setState(() {
        _preparing = false;
        _previewOpen = true;
      });
      final accepted = await showDialog<bool>(
        context: context,
        animationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (dialog) => Consumer(
          builder: (context, dialogRef, _) {
            // Watching invalidation disables even a dialog already on screen.
            dialogRef.watch(galleryPermissionProvider);
            dialogRef.watch(galleryReadScopeProvider);
            dialogRef.watch(reviewEpochProvider);
            dialogRef.watch(swipeControllerProvider);
            final l = GalleryLocalizations.of(context);
            final enabled = dialogRef.watch(trashExecutionEnabledProvider);
            final recovery = dialogRef.watch(trashRecoveryControllerProvider);
            return GalleryConfirmation(
              title: l.reviewConfirmTitle,
              message:
                  '${selection.protectedCount == 0 && selection.missingCount == 0 ? l.reviewConfirmCount(selection.items.length) : l.reviewSelection(selection.items.length, selection.protectedCount, selection.missingCount)}\n\n${l.trashConfirmBody}',
              detailsLabel: l.reviewDetailsTitle,
              details: '${l.trashPolicy}\n\n${l.trashRetention}',
              confirmLabel: widget.onSnapshot != null
                  ? l.reviewFinish
                  : l.reviewSystemAction,
              onConfirm:
                  (widget.onSnapshot == null && !enabled) ||
                      (widget.onSnapshot == null &&
                          (selection.protectedCount > 0 ||
                              selection.missingCount > 0)) ||
                      selection.items.isEmpty ||
                      recovery.busy ||
                      recovery.blocked ||
                      !current()
                  ? null
                  : () {
                      if (!mounted || !current()) return;
                      widget.onSnapshot?.call(selection);
                      Navigator.pop(dialog, true);
                    },
              onCancel: () => Navigator.pop(dialog),
            );
          },
        ),
      );
      if (accepted == true &&
          mounted &&
          current() &&
          widget.onSnapshot == null &&
          ref.read(trashExecutionEnabledProvider)) {
        await ref
            .read(swipeControllerProvider.notifier)
            .executeTrash(executionSnapshot(selection));
      }
    } catch (_) {
      if (mounted) setState(() => _problem = true);
    } finally {
      if (mounted) {
        setState(() {
          _preparing = false;
          _previewOpen = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = GalleryLocalizations.of(context);
    final access = ref.watch(galleryPermissionProvider);
    ref.listen(reviewEpochProvider, (_, _) {
      setState(_reset);
      _top();
    });
    ref.listen(galleryReadScopeProvider, (_, _) {
      setState(_reset);
      _top();
    });
    final key = (
      sessionId: widget.sessionId,
      after: _after,
      revision: _revision,
    );
    final asyncPage = ref.watch(reviewPageProvider(key));
    final page = !asyncPage.isLoading && !asyncPage.hasError && access.canRead
        ? asyncPage.asData?.value
        : null;
    final write = ref.watch(swipeControllerProvider);
    final canPrepare =
        widget.onSnapshot != null || ref.watch(trashExecutionEnabledProvider);
    final busy = _preparing || _previewOpen || _confirming || write.busy;
    final backLocked =
        busy ||
        write.retry != null ||
        write.undoRetry != null ||
        write.reviewRetry != null;
    final locked =
        busy ||
        write.unresolved ||
        !access.canRead ||
        page == null ||
        page.blocked ||
        ref.watch(trashRecoveryControllerProvider).busy ||
        ref.watch(trashRecoveryControllerProvider).blocked;
    final recovery = ref.watch(trashRecoveryControllerProvider);
    final report = write.trashSessionId == widget.sessionId
        ? write.trashReport
        : null;
    final header = <Widget>[
      const TrashRecoveryPanel(),
      if (write.trashSessionId == widget.sessionId && write.busy)
        GalleryLoadingIndicator(label: l.trashExecuting),
      if (report != null) ...[
        GalleryNotice(
          message: report.status == TrashExecutionStatus.completed
              ? l.trashComplete
              : report.status == TrashExecutionStatus.recoveryRequired
              ? l.trashUncertain
              : l.trashPartial,
        ),
        Text(
          l.trashCounts(
            report.success,
            report.cancelled,
            report.failed,
            report.unknown,
            report.notRequested,
          ),
        ),
      ],
      if (report == null && (recovery.busy || recovery.blocked))
        GalleryNotice(message: l.trashUncertain),
      if (!access.canRead)
        GalleryNotice(
          message: l.homeAccessLost,
          kind: GalleryNoticeKind.warning,
        )
      else if (asyncPage.isLoading)
        GalleryLoadingIndicator(label: l.swipeLoading)
      else if (asyncPage.hasError) ...[
        GalleryNotice(message: l.reviewError, kind: GalleryNoticeKind.error),
        GalleryAction(
          label: l.commonRetry,
          onPressed: busy
              ? null
              : () {
                  setState(_reset);
                  ref.invalidate(reviewPageProvider);
                },
        ),
      ],
      if (access.permission == PermissionState.limited)
        GalleryNotice(message: l.permissionLimited),
      if (page != null) ...[
        Semantics(
          liveRegion: true,
          child: Text(
            l.reviewCount(page.count),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        Text(l.reviewCandidateHelp),
        Text(
          l.reviewSummary(page.count, page.knownBytes, page.unknownSizes),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        ExpansionTile(
          key: const ValueKey('review-details'),
          tilePadding: EdgeInsets.zero,
          title: Text(l.reviewDetailsTitle),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '${l.reviewSizeHelp}\n\n${l.trashPolicy}\n\n${l.trashRetention}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
        if (!canPrepare && page.count > 0)
          GalleryNotice(message: l.reviewNativeUnavailable),
        if (page.blocked)
          GalleryNotice(
            message: l.reviewBlocked,
            kind: GalleryNoticeKind.warning,
          ),
        if (page.count == 0) Text(l.reviewEmpty),
      ],
      if (write.reviewSessionId == widget.sessionId &&
          write.failure != null) ...[
        GalleryNotice(
          message: write.reviewRetry != null
              ? l.swipeUnconfirmed
              : l.reviewError,
          kind: GalleryNoticeKind.error,
          announce: true,
        ),
        if (write.reviewRetry != null)
          GalleryAction(
            label: l.commonRetry,
            onPressed: busy || !access.canRead
                ? null
                : () {
                    final retry = ref
                        .read(swipeControllerProvider.notifier)
                        .retry;
                    if (write.reviewRetry?.edit == ReviewEdit.clear) {
                      _saveClear(retry);
                    } else {
                      retry();
                    }
                  },
          ),
      ],
      if (_preparing || write.busy)
        GalleryNotice(message: l.swipeSaving, announce: true),
      if (_problem)
        GalleryNotice(
          message: l.reviewError,
          kind: GalleryNoticeKind.error,
          announce: true,
        ),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: l.commonBack,
            onPressed: backLocked ? null : _back,
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(l.reviewTitle),
        ),
        bottomNavigationBar: page == null
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    GalleryLayout.inset,
                    12,
                    GalleryLayout.inset,
                    12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: GalleryLayout.controlGap,
                    children: [
                      if (canPrepare)
                        GalleryAction(
                          label: l.reviewPrepare,
                          busy: _preparing,
                          onPressed: locked || page.count == 0
                              ? null
                              : () => _prepare(page),
                        ),
                      GalleryAction(
                        label: l.reviewSaveExit,
                        kind: canPrepare
                            ? GalleryActionKind.secondary
                            : GalleryActionKind.primary,
                        onPressed: backLocked ? null : widget.onExit,
                      ),
                      TextButton(
                        onPressed: locked || page.count == 0
                            ? null
                            : () => _clear(page),
                        child: Text(l.reviewClear, textAlign: TextAlign.center),
                      ),
                    ],
                  ),
                ),
              ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 608),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final textScale =
                      MediaQuery.textScalerOf(context).scale(14) / 14;
                  final columns = (constraints.maxWidth / (100 * textScale))
                      .floor()
                      .clamp(1, 5);
                  final items = page?.items ?? const <ReviewItem>[];
                  final rows = (items.length / columns).ceil();
                  return CustomScrollView(
                    controller: _scroll,
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          GalleryLayout.inset,
                          12,
                          GalleryLayout.inset,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final child in header)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: child,
                                ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(
                          horizontal: GalleryLayout.inset,
                        ),
                        sliver: SliverList.builder(
                          key: const ValueKey('review-photo-grid'),
                          itemCount: rows,
                          itemBuilder: (context, row) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (
                                  var column = 0;
                                  column < columns;
                                  column++
                                ) ...[
                                  if (column > 0) const SizedBox(width: 8),
                                  Expanded(
                                    child:
                                        row * columns + column >= items.length
                                        ? const SizedBox.shrink()
                                        : ReviewPhotoTile(
                                            key: ValueKey(
                                              items[row * columns + column]
                                                  .media
                                                  .id,
                                            ),
                                            item: items[row * columns + column],
                                            enabled: !locked,
                                            onRemove: () => ref
                                                .read(
                                                  swipeControllerProvider
                                                      .notifier,
                                                )
                                                .editReview(
                                                  page!,
                                                  remove:
                                                      items[row * columns +
                                                              column]
                                                          .media
                                                          .id,
                                                ),
                                          ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.all(GalleryLayout.inset),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: GalleryLayout.controlGap,
                            children: [
                              if (_previous.isNotEmpty)
                                GalleryAction(
                                  label: l.reviewPrevious,
                                  kind: GalleryActionKind.secondary,
                                  onPressed: locked
                                      ? null
                                      : () {
                                          setState(
                                            () =>
                                                _after = _previous.removeLast(),
                                          );
                                          _top();
                                        },
                                ),
                              if (page?.nextAfter != null)
                                GalleryAction(
                                  label: l.reviewNext,
                                  kind: GalleryActionKind.secondary,
                                  onPressed: locked
                                      ? null
                                      : () {
                                          setState(() {
                                            _previous.add(_after);
                                            _after = page.nextAfter;
                                            _revision = page.revision;
                                          });
                                          _top();
                                        },
                                ),
                              GalleryAction(
                                label: l.commonBack,
                                kind: GalleryActionKind.secondary,
                                onPressed: backLocked ? null : _back,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
