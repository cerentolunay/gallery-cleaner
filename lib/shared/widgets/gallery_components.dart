import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../l10n/gallery_localizations.dart';

enum GalleryActionKind { primary, secondary, keep, candidate }

/// Shared recoverable loading/empty/error presentation; the caller owns IO.
class GalleryStateView extends StatelessWidget {
  const GalleryStateView({
    required this.title,
    required this.icon,
    this.message,
    this.onAction,
    this.actionLabel,
    this.compact = false,
    super.key,
  });
  final String title;
  final IconData icon;
  final String? message;
  final VoidCallback? onAction;
  final String? actionLabel;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final palette = GalleryPalette.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: compact ? 16 : 32,
            horizontal: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: compact ? 56 : 88,
                  height: compact ? 56 : 88,
                  decoration: BoxDecoration(
                    color: palette['primaryContainer'],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: compact ? 28 : 42,
                    color: palette['primary'],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: compact
                      ? Theme.of(context).textTheme.titleMedium
                      : Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: palette['muted']),
                ),
              ],
              if (actionLabel != null) ...[
                const SizedBox(height: 24),
                GalleryAction(label: actionLabel!, onPressed: onAction),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class GalleryAction extends StatelessWidget {
  const GalleryAction({
    required this.label,
    required this.onPressed,
    this.kind = GalleryActionKind.primary,
    this.busy = false,
    this.disabledReason,
    this.focusNode,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final GalleryActionKind kind;
  final bool busy;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final colors = GalleryPalette.of(context);
    final l10n = GalleryLocalizations.of(context);
    final isDisabled = busy || onPressed == null;
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (busy) ...[
          GalleryLoadingIndicator(label: l10n.commonWorking, compact: true),
          SizedBox(width: GalleryLayout.controlGap),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    final callback = isDisabled ? null : onPressed;
    ButtonStyle? decisionStyle;
    if (!isDisabled &&
        (kind == GalleryActionKind.keep ||
            kind == GalleryActionKind.candidate)) {
      final role = kind == GalleryActionKind.keep ? 'keep' : 'candidate';
      decisionStyle = ButtonStyle(
        backgroundColor: WidgetStatePropertyAll(colors[role]),
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.pressed)
                ? colors[kind == GalleryActionKind.keep
                      ? 'onKeep'
                      : 'onCandidate']
                : Colors.transparent,
            width: states.contains(WidgetState.pressed)
                ? GalleryLayout.value('layout', 'focusRingWidth')
                : 1,
          ),
        ),
        foregroundColor: WidgetStatePropertyAll(
          colors[kind == GalleryActionKind.keep ? 'onKeep' : 'onCandidate'],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GalleryFocusRing(
          child: Semantics(
            liveRegion: busy,
            child: kind == GalleryActionKind.secondary
                ? OutlinedButton(
                    focusNode: focusNode,
                    onPressed: callback,
                    child: child,
                  )
                : FilledButton(
                    focusNode: focusNode,
                    onPressed: callback,
                    style: decisionStyle,
                    child: child,
                  ),
          ),
        ),
        if (isDisabled && disabledReason != null) ...[
          SizedBox(height: GalleryLayout.controlGap),
          Text(disabledReason!, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

class GalleryLoadingIndicator extends StatelessWidget {
  const GalleryLoadingIndicator({
    required this.label,
    this.compact = false,
    super.key,
  });
  final String label;
  final bool compact;
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    excludeSemantics: true,
    child: SizedBox.square(
      dimension: compact
          ? GalleryLayout.value('icon', 'inline')
          : GalleryLayout.value('icon', 'empty'),
      child: MediaQuery.disableAnimationsOf(context)
          ? const Icon(Icons.hourglass_empty)
          : CircularProgressIndicator(strokeWidth: 2),
    ),
  );
}

enum GalleryNoticeKind { info, protected, warning, error, unknown }

class GalleryNotice extends StatelessWidget {
  const GalleryNotice({
    required this.message,
    this.kind = GalleryNoticeKind.info,
    this.announce = false,
    super.key,
  });
  final String message;
  final GalleryNoticeKind kind;
  final bool announce;
  @override
  Widget build(BuildContext context) {
    final colors = GalleryPalette.of(context);
    final (background, foreground, icon) = switch (kind) {
      GalleryNoticeKind.info => ('surfaceAlt', 'onSurface', Icons.info_outline),
      GalleryNoticeKind.protected => ('keep', 'onKeep', Icons.favorite_border),
      GalleryNoticeKind.warning => (
        'warning',
        'onWarning',
        Icons.warning_amber,
      ),
      GalleryNoticeKind.error => ('error', 'onError', Icons.error_outline),
      GalleryNoticeKind.unknown => ('warning', 'onWarning', Icons.help_outline),
    };
    return Semantics(
      container: true,
      liveRegion: announce,
      child: Container(
        padding: EdgeInsets.all(GalleryLayout.inset),
        decoration: BoxDecoration(
          color: colors[background],
          borderRadius: BorderRadius.circular(GalleryLayout.controlRadius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(child: Icon(icon, color: colors[foreground])),
            SizedBox(width: GalleryLayout.controlGap),
            Expanded(
              child: Text(
                message,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: colors[foreground]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GalleryPhotoPreview extends StatelessWidget {
  const GalleryPhotoPreview({
    this.bytes,
    this.loading = false,
    this.semanticLabel,
    super.key,
  });
  final Uint8List? bytes;
  final bool loading;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) {
    final l10n = GalleryLocalizations.of(context);
    Widget unavailable() => Padding(
      padding: EdgeInsets.all(GalleryLayout.inset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ExcludeSemantics(
            child: Icon(Icons.image_not_supported_outlined),
          ),
          Text(l10n.photoPreviewUnavailable, textAlign: TextAlign.center),
        ],
      ),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 160),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: GalleryPalette.of(context)['surfaceAlt'],
        borderRadius: BorderRadius.circular(GalleryLayout.cardRadius),
      ),
      child: loading
          ? GalleryLoadingIndicator(label: l10n.photoPreviewLoading)
          : bytes == null
          ? unavailable()
          : ClipRRect(
              borderRadius: BorderRadius.circular(GalleryLayout.cardRadius),
              child: Image.memory(
                bytes!,
                fit: BoxFit.contain,
                semanticLabel: semanticLabel ?? l10n.photoPreviewLabel,
                errorBuilder: (_, _, _) => unavailable(),
              ),
            ),
    );
  }
}

class GalleryProgress extends StatelessWidget {
  const GalleryProgress({required this.index, required this.total, super.key});
  final int index;
  final int total;
  @override
  Widget build(BuildContext context) {
    if (total < 0 || index < 0 || index > total) {
      throw ArgumentError('Invalid progress');
    }
    final l10n = GalleryLocalizations.of(context);
    final label = l10n.sessionProgress(index, total);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label),
          SizedBox(height: GalleryLayout.controlGap),
          LinearProgressIndicator(value: total == 0 ? 0 : index / total),
        ],
      ),
    );
  }
}

class GallerySessionCard extends StatelessWidget {
  const GallerySessionCard({
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onPressed,
    this.busy = false,
    this.featured = false,
    super.key,
  });
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback? onPressed;
  final bool busy;
  final bool featured;
  @override
  Widget build(BuildContext context) => Card(
    color: featured ? GalleryPalette.of(context)['surfaceAlt'] : null,
    child: Padding(
      padding: EdgeInsets.all(GalleryLayout.inset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          SizedBox(height: GalleryLayout.controlGap),
          Text(description),
          SizedBox(height: GalleryLayout.gap),
          GalleryAction(
            label: actionLabel,
            onPressed: onPressed,
            busy: busy,
            kind: featured
                ? GalleryActionKind.primary
                : GalleryActionKind.secondary,
          ),
        ],
      ),
    ),
  );
}

/// Visual confirmation only. The caller owns application/native decisions.
class GalleryConfirmation extends StatelessWidget {
  const GalleryConfirmation({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.onConfirm,
    required this.onCancel,
    this.detailsLabel,
    this.details,
    super.key,
  });
  final String title;
  final String message;
  final String confirmLabel;
  final VoidCallback? onConfirm;
  final VoidCallback onCancel;
  final String? detailsLabel;
  final String? details;
  @override
  Widget build(BuildContext context) => AlertDialog(
    actionsOverflowButtonSpacing: GalleryLayout.controlGap,
    scrollable: true,
    title: Text(title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(message),
        if (detailsLabel != null && details != null)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(detailsLabel!),
            children: [Text(details!)],
          ),
      ],
    ),
    actions: [
      OutlinedButton(
        onPressed: onCancel,
        child: Text(GalleryLocalizations.of(context).commonCancel),
      ),
      FilledButton(onPressed: onConfirm, child: Text(confirmLabel)),
    ],
  );
}

class _GalleryFocusRing extends StatefulWidget {
  const _GalleryFocusRing({required this.child});
  final Widget child;
  @override
  State<_GalleryFocusRing> createState() => _GalleryFocusRingState();
}

class _GalleryFocusRingState extends State<_GalleryFocusRing> {
  bool _focused = false;
  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (focused) => setState(() => _focused = focused),
    child: Container(
      padding: EdgeInsets.all(GalleryLayout.value('layout', 'focusRingOffset')),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          GalleryLayout.controlRadius +
              GalleryLayout.value('layout', 'focusRingOffset') +
              GalleryLayout.value('layout', 'focusRingWidth'),
        ),
        border: Border.all(
          color: _focused
              ? GalleryPalette.of(context)['focus']
              : Colors.transparent,
          width: GalleryLayout.value('layout', 'focusRingWidth'),
        ),
      ),
      child: widget.child,
    ),
  );
}
