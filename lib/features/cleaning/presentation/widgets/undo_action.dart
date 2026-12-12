import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/gallery_localizations.dart';
import '../../../../shared/widgets/gallery_components.dart';
import '../../../gallery/gallery_permission_providers.dart';
import '../../application/swipe_controller.dart';
import '../../trash_recovery_providers.dart';

/// Reused by the photo screen and the existing review route. No DB/native IO.
class UndoAction extends ConsumerStatefulWidget {
  const UndoAction({
    required this.sessionId,
    this.disabled = false,
    this.onUndone,
    super.key,
  });
  final String sessionId;
  final bool disabled;
  final VoidCallback? onUndone;
  @override
  ConsumerState<UndoAction> createState() => _UndoActionState();
}

class _UndoActionState extends ConsumerState<UndoAction> {
  Future<void> _run(Future<bool> Function() action) async {
    final id = widget.sessionId;
    final revision = ref.read(galleryPermissionProvider).revision;
    final undone = await action();
    if (!mounted || !undone || id != widget.sessionId) return;
    final access = ref.read(galleryPermissionProvider);
    if (access.canRead && access.revision == revision) widget.onUndone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = GalleryLocalizations.of(context);
    final access = ref.watch(galleryPermissionProvider);
    final state = ref.watch(swipeControllerProvider);
    final recovery = ref.watch(trashRecoveryControllerProvider);
    final latest = ref.watch(undoTargetProvider(widget.sessionId));
    final target = latest.isLoading || latest.hasError
        ? null
        : latest.asData?.value;
    final unresolved =
        state.undoRetry != null ||
        state.retry != null ||
        state.reviewRetry != null ||
        state.trashInDoubt ||
        recovery.busy ||
        recovery.blocked;
    final ownUndo = state.undoSessionId == widget.sessionId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GalleryAction(
          label: l10n.swpAction3,
          kind: GalleryActionKind.secondary,
          disabledReason: l10n.undoUnavailable,
          onPressed:
              widget.disabled ||
                  !access.canRead ||
                  state.busy ||
                  unresolved ||
                  target == null
              ? null
              : () => _run(
                  () => ref.read(swipeControllerProvider.notifier).undo(target),
                ),
        ),
        if (latest.hasError && access.canRead) ...[
          GalleryNotice(
            message: l10n.undoLoadError,
            kind: GalleryNoticeKind.error,
          ),
          GalleryAction(
            label: l10n.commonRetry,
            kind: GalleryActionKind.secondary,
            onPressed: state.busy || widget.disabled
                ? null
                : () => ref.invalidate(undoTargetProvider(widget.sessionId)),
          ),
        ],
        if (ownUndo && state.undoRetry != null && access.canRead) ...[
          GalleryNotice(
            message: l10n.undoUnconfirmed,
            kind: GalleryNoticeKind.error,
            announce: true,
          ),
          GalleryAction(
            label: l10n.commonRetry,
            onPressed: state.busy || widget.disabled
                ? null
                : () => _run(ref.read(swipeControllerProvider.notifier).retry),
          ),
        ] else if (ownUndo && state.failure != null && access.canRead)
          GalleryNotice(
            message: l10n.undoError,
            kind: GalleryNoticeKind.error,
            announce: true,
          ),
        if (ownUndo && state.busy)
          GalleryNotice(message: l10n.undoSaving, announce: true),
      ],
    );
  }
}
