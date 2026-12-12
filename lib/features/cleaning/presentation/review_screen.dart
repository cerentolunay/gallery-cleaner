import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme.dart';
import '../../../core/result.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../../gallery/application/gallery_read_scope.dart';
import '../../gallery/application/gallery_thumbnail_provider.dart';
import '../../gallery/gallery_permission_providers.dart';
import '../application/swipe_controller.dart';
import '../application/swipe_snapshot.dart';
import '../domain/cleaning_session.dart';
import '../domain/review_repository.dart';
import '../domain/trash_operation_repository.dart';
import '../review_providers.dart';
import '../trash_execution_providers.dart';
import '../trash_recovery_providers.dart';
import 'widgets/trash_recovery_panel.dart';
import 'widgets/undo_action.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({
    required this.sessionId,
    required this.onBack,
    required this.onUndone,
    super.key,
  });
  final String sessionId;
  final VoidCallback onBack, onUndone;
  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  final _previous = <int>[];
  int _after = -1;
  int? _revision;
  bool _preparing = false, _modal = false, _prepareFailed = false;
  ReviewRequest get _request =>
      (sessionId: widget.sessionId, after: _after, revision: _revision);

  Future<void> _afterUndo() async {
    final revision = ref.read(galleryPermissionProvider).revision;
    _reset();
    try {
      final snapshot = await ref.read(
        swipeSnapshotProvider(widget.sessionId).future,
      );
      if (mounted &&
          ref.read(galleryPermissionProvider).canRead &&
          ref.read(galleryPermissionProvider).revision == revision &&
          snapshot?.position.session.status == CleaningSessionStatus.active) {
        widget.onUndone();
      }
    } catch (_) {
      /* The normal page retry remains available. */
    }
  }

  void _reset() {
    if (!mounted) return;
    setState(() {
      _after = -1;
      _revision = null;
      _previous.clear();
      _prepareFailed = false;
    });
    ref.invalidate(reviewPageProvider);
  }

  Future<void> _edit(ReviewCommand command) async {
    final saved = await ref
        .read(swipeControllerProvider.notifier)
        .editReview(command);
    if (saved) _reset();
  }

  Future<void> _clear(ReviewSummary summary) async {
    if (_modal || _preparing || ref.read(swipeControllerProvider).busy) return;
    final l10n = GalleryLocalizations.of(context);
    final permission = ref.read(galleryPermissionProvider).revision;
    setState(() => _modal = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => GalleryConfirmation(
        title: l10n.reviewClearTitle,
        message: l10n.reviewClearBody,
        confirmLabel: l10n.reviewClear,
        onConfirm: () => Navigator.of(ctx).pop(true),
        onCancel: () => Navigator.of(ctx).pop(false),
      ),
    );
    if (!mounted) return;
    setState(() => _modal = false);
    final access = ref.read(galleryPermissionProvider);
    if (confirmed == true && access.canRead && access.revision == permission) {
      await _edit(ref.read(reviewControllerProvider).command(summary));
    }
  }

  Future<void> _prepare(ReviewSummary summary) async {
    final write = ref.read(swipeControllerProvider);
    if (_preparing ||
        _modal ||
        write.busy ||
        write.trashInDoubt ||
        write.retry != null ||
        write.undoRetry != null ||
        write.reviewRetry != null) {
      return;
    }
    final access = ref.read(galleryPermissionProvider);
    if (!access.canRead) return;
    final scope = ref.read(galleryReadScopeProvider);
    bool current() =>
        mounted &&
        ref.read(galleryPermissionProvider).canRead &&
        ref.read(galleryPermissionProvider).revision == access.revision &&
        identical(ref.read(galleryReadScopeProvider), scope);
    setState(() {
      _preparing = true;
      _prepareFailed = false;
    });
    final result = await ref
        .read(reviewControllerProvider)
        .prepare(summary, isCurrent: current);
    if (!mounted) return;
    setState(() => _preparing = false);
    if (!current()) return;
    if (result is! Success<ReviewSnapshot>) {
      setState(() => _prepareFailed = true);
      return;
    }
    final snapshot = result.value;
    final l10n = GalleryLocalizations.of(context);
    setState(() => _modal = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Consumer(
        builder: (context, dialogRef, _) {
          final enabled = dialogRef.watch(trashExecutionEnabledProvider);
          dialogRef.watch(galleryPermissionProvider);
          dialogRef.watch(galleryReadScopeProvider);
          final write = dialogRef.watch(swipeControllerProvider);
          return GalleryConfirmation(
            title: l10n.reviewCount(snapshot.media.length),
            message:
                '${l10n.reviewBytesSummary(snapshot.knownBytes, snapshot.unknownSizes)}\n\n${l10n.trashPolicy}\n\n${enabled ? l10n.trashConfirmBody : l10n.reviewNativeUnavailable}',
            confirmLabel: l10n.reviewSystemAction,
            onConfirm:
                enabled &&
                    current() &&
                    !write.busy &&
                    !write.trashInDoubt &&
                    write.retry == null &&
                    write.undoRetry == null &&
                    write.reviewRetry == null
                ? () => Navigator.of(ctx).pop(true)
                : null,
            onCancel: () => Navigator.of(ctx).pop(false),
          );
        },
      ),
    );
    if (!mounted) return;
    setState(() => _modal = false);
    if (confirmed == true &&
        current() &&
        ref.read(trashExecutionEnabledProvider)) {
      await ref.read(swipeControllerProvider.notifier).executeTrash(snapshot);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = GalleryLocalizations.of(context);
    final access = ref.watch(galleryPermissionProvider);
    final write = ref.watch(swipeControllerProvider);
    final recovery = ref.watch(trashRecoveryControllerProvider);
    final asyncPage = ref.watch(reviewPageProvider(_request));
    final page = asyncPage.isLoading || asyncPage.hasError
        ? null
        : asyncPage.asData?.value;
    final unresolved =
        write.retry != null ||
        write.undoRetry != null ||
        write.reviewRetry != null ||
        write.trashInDoubt ||
        recovery.busy ||
        recovery.blocked;
    final busy = write.busy || _preparing || _modal;
    final disabled =
        busy || unresolved || !access.canRead || page?.summary.editable != true;
    final children = <Widget>[const TrashRecoveryPanel()];
    final executing = write.trashSessionId == widget.sessionId;
    final report = executing ? write.trashReport : null;
    if (executing && write.busy) {
      children.add(GalleryLoadingIndicator(label: l10n.trashExecuting));
    } else if (report != null) {
      children.addAll([
        GalleryNotice(
          message: report.status == TrashExecutionStatus.completed
              ? l10n.trashComplete
              : report.status == TrashExecutionStatus.recoveryRequired
              ? l10n.trashUncertain
              : l10n.trashPartial,
          kind: report.status == TrashExecutionStatus.completed
              ? GalleryNoticeKind.info
              : GalleryNoticeKind.warning,
          announce: true,
        ),
        Text(
          l10n.trashCounts(
            report.success,
            report.cancelled,
            report.failed,
            report.unknown,
            report.notRequested,
          ),
        ),
      ]);
    } else if (executing && write.trashInDoubt) {
      children.add(
        GalleryNotice(
          message: l10n.trashUncertain,
          kind: GalleryNoticeKind.warning,
          announce: true,
        ),
      );
    } else if (!access.canRead) {
      children.add(GalleryNotice(message: l10n.homeAccessLost));
    } else if (asyncPage.isLoading) {
      children.add(GalleryLoadingIndicator(label: l10n.reviewPreparing));
    } else if (asyncPage.hasError || page == null) {
      children.addAll([
        GalleryNotice(
          message: l10n.reviewLoadError,
          kind: GalleryNoticeKind.error,
        ),
        GalleryAction(label: l10n.commonRetry, onPressed: busy ? null : _reset),
      ]);
    } else {
      final summary = page.summary;
      children.addAll([
        Text(
          l10n.reviewCount(summary.count),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(l10n.reviewBytesSummary(summary.knownBytes, summary.unknownSizes)),
        Text(l10n.candidateHelp),
        if (!summary.editable)
          GalleryNotice(
            message: l10n.reviewLocked,
            kind: GalleryNoticeKind.warning,
          ),
        if (summary.count == 0) Text(l10n.reviewEmpty),
        for (final item in page.items)
          _ReviewTile(
            item: item,
            onRemove: disabled
                ? null
                : () => _edit(
                    ref
                        .read(reviewControllerProvider)
                        .command(summary, mediaId: item.stored.id),
                  ),
          ),
        if (_previous.isNotEmpty)
          GalleryAction(
            label: l10n.reviewPrevious,
            kind: GalleryActionKind.secondary,
            onPressed: busy
                ? null
                : () => setState(() => _after = _previous.removeLast()),
          ),
        if (page.hasMore)
          GalleryAction(
            label: l10n.reviewNext,
            kind: GalleryActionKind.secondary,
            onPressed: busy || page.items.isEmpty
                ? null
                : () => setState(() {
                    _previous.add(_after);
                    _after = page.items.last.ordinal;
                    _revision = summary.revision;
                  }),
          ),
        GalleryAction(
          label: l10n.reviewContinueConfirmation,
          onPressed:
              disabled ||
                  summary.count == 0 ||
                  page.items.any((item) => !item.eligible)
              ? null
              : () => _prepare(summary),
        ),
        GalleryAction(
          label: l10n.reviewClear,
          kind: GalleryActionKind.secondary,
          onPressed: disabled || summary.count == 0
              ? null
              : () => _clear(summary),
        ),
      ]);
    }
    if (executing &&
        !write.busy &&
        write.failure != null &&
        !write.trashInDoubt) {
      children.add(
        GalleryNotice(
          message: l10n.trashStartFailed,
          kind: GalleryNoticeKind.error,
          announce: true,
        ),
      );
    }
    if (_prepareFailed && access.canRead) {
      children.addAll([
        GalleryNotice(
          message: l10n.reviewPrepareError,
          kind: GalleryNoticeKind.error,
          announce: true,
        ),
        GalleryAction(
          label: l10n.commonRetry,
          kind: GalleryActionKind.secondary,
          onPressed: busy ? null : _reset,
        ),
      ]);
    }
    if (write.reviewSessionId == widget.sessionId && access.canRead) {
      if (write.busy) {
        children.add(GalleryNotice(message: l10n.reviewSaving, announce: true));
      } else if (write.reviewRetry != null) {
        children.addAll([
          GalleryNotice(
            message: l10n.reviewUnconfirmed,
            kind: GalleryNoticeKind.error,
            announce: true,
          ),
          GalleryAction(
            label: l10n.commonRetry,
            onPressed: busy
                ? null
                : () async {
                    if (await ref
                        .read(swipeControllerProvider.notifier)
                        .retry()) {
                      _reset();
                    }
                  },
          ),
        ]);
      } else if (write.failure != null) {
        children.addAll([
          GalleryNotice(
            message: l10n.reviewEditError,
            kind: GalleryNoticeKind.error,
            announce: true,
          ),
          GalleryAction(
            label: l10n.commonRetry,
            kind: GalleryActionKind.secondary,
            onPressed: busy ? null : _reset,
          ),
        ]);
      }
    }
    children.addAll([
      UndoAction(
        sessionId: widget.sessionId,
        disabled:
            _preparing ||
            _modal ||
            write.trashInDoubt ||
            report != null ||
            (executing && write.busy),
        onUndone: _afterUndo,
      ),
      GalleryAction(
        label: l10n.commonBack,
        kind: GalleryActionKind.secondary,
        onPressed: busy ? null : widget.onBack,
      ),
    ]);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) widget.onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.reviewTitle),
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: l10n.commonBack,
            onPressed: busy ? null : widget.onBack,
            icon: const Icon(Icons.arrow_back),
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
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) SizedBox(height: GalleryLayout.gap),
                      children[i],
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

class _ReviewTile extends ConsumerWidget {
  const _ReviewTile({required this.item, required this.onRemove});
  final ReviewItem item;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = GalleryLocalizations.of(context);
    final current = item.current;
    final preview = current == null
        ? null
        : ref.watch(sizedGalleryThumbnailProvider((id: current.id, size: 192)));
    final bytes = preview == null || preview.isLoading || preview.hasError
        ? null
        : preview.asData?.value;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(GalleryLayout.gap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: bytes == null
                  ? const Icon(Icons.image_not_supported_outlined)
                  : Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.image_not_supported_outlined),
                    ),
            ),
            SizedBox(width: GalleryLayout.gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.reviewPhotoLabel(item.ordinal + 1)),
                  if (current == null)
                    Text(l10n.reviewMissing)
                  else if (!item.eligible)
                    Text(l10n.reviewProtected),
                  GalleryAction(
                    label: l10n.reviewRemove,
                    kind: GalleryActionKind.secondary,
                    onPressed: onRemove,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
