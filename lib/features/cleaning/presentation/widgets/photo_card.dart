import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme.dart';
import '../../../../l10n/gallery_localizations.dart';
import '../../../../shared/widgets/gallery_components.dart';
import '../../domain/swipe_decision.dart';
import 'swipe_motion.dart';
import 'swipe_action_button.dart';

typedef PhotoDecision = Future<bool> Function(SwipeDecision decision);

/// Presentation only. The caller owns persistence and advancing to a new photo.
/// Null callback never impersonates a successful decision in the product.
class PhotoCard extends StatefulWidget {
  const PhotoCard({
    required this.identity,
    required this.bytes,
    required this.candidateAllowed,
    required this.onRetry,
    this.onDecision,
    this.enabled = true,
    this.loading = false,
    this.aspectRatio = 1,
    this.height,
    this.centerAction,
    this.onActivityChanged,
    super.key,
  });
  final Object identity;
  final Uint8List? bytes;
  final bool candidateAllowed, enabled, loading;
  final double aspectRatio;
  final double? height;
  final Widget? centerAction;
  final ValueChanged<bool>? onActivityChanged;
  final PhotoDecision? onDecision;
  final VoidCallback onRetry;
  @override
  State<PhotoCard> createState() => _PhotoCardState();
}

class _PhotoCardState extends State<PhotoCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;
  Animation<double>? _movement;
  Offset _motionStart = Offset.zero;
  Offset _motionEnd = Offset.zero;
  double _exitDrop = 0;
  double _dx = 0, _dy = 0, _width = 1;
  Offset? _origin;
  int _generation = 0;
  bool _pending = false,
      _decoded = false,
      _decodeFailed = false,
      _failed = false;
  Object? _acceptedFor;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(vsync: this)
      ..addListener(() {
        if (mounted && _movement != null) {
          final progress = _movement!.value;
          final point = Offset.lerp(_motionStart, _motionEnd, progress)!;
          setState(() {
            _dx = point.dx;
            _dy = point.dy + _exitDrop * progress * progress;
          });
        }
      });
  }

  @override
  void didUpdateWidget(PhotoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newPhoto = oldWidget.identity != widget.identity;
    final newBytes = !identical(oldWidget.bytes, widget.bytes);
    if (newPhoto ||
        newBytes ||
        oldWidget.enabled != widget.enabled ||
        oldWidget.candidateAllowed != widget.candidateAllowed) {
      _generation++;
      _animation.stop();
      _dx = _dy = 0;
      _origin = null;
      _failed = false;
      if (newPhoto) _acceptedFor = null;
      if (newPhoto || newBytes) {
        _decoded = false;
        _decodeFailed = false;
      }
      // An outstanding callback still owns the single-flight lock until it
      // settles, even if access is revoked and re-granted in the meantime.
    }
  }

  bool _eligible(SwipeDecision decision) =>
      widget.enabled &&
      _decoded &&
      !_decodeFailed &&
      !widget.loading &&
      widget.bytes != null &&
      widget.onDecision != null &&
      _acceptedFor != widget.identity &&
      (decision == SwipeDecision.keep || widget.candidateAllowed);

  Future<bool> _animate(Offset target, String token, {double drop = 0}) async {
    if (!mounted) return false;
    final duration = GalleryMotion.duration(context, token);
    if (duration == Duration.zero) {
      setState(() {
        _dx = target.dx;
        _dy = target.dy;
      });
      return true;
    }
    _motionStart = Offset(_dx, _dy);
    _motionEnd = target;
    _exitDrop = drop;
    _animation.duration = duration;
    _movement = _animation.drive(CurveTween(curve: const Cubic(.2, 0, 0, 1)));
    try {
      await _animation.forward(from: 0).orCancel;
      return true;
    } on TickerCanceled {
      return false;
    }
  }

  Future<void> _return() async {
    if (_pending) return;
    setState(() => _pending = true);
    widget.onActivityChanged?.call(true);
    try {
      await _animate(Offset.zero, 'snapBackMs');
    } finally {
      if (mounted) {
        setState(() => _pending = false);
        widget.onActivityChanged?.call(false);
      }
    }
  }

  Future<void> _decide(SwipeDecision decision) async {
    if (_pending || !_eligible(decision)) return;
    final generation = _generation;
    final identity = widget.identity;
    final callback = widget.onDecision!;
    setState(() {
      _pending = true;
      _failed = false;
    });
    widget.onActivityChanged?.call(true);
    try {
      final exitX = (decision == SwipeDecision.keep ? 1 : -1) * _width * 1.2;
      final animated = await _animate(
        Offset(exitX, _dy),
        'decisionMs',
        drop: SwipeMotion.drop(dx: exitX - _dx, width: _width),
      );
      if (!mounted ||
          !animated ||
          generation != _generation ||
          !_eligible(decision)) {
        return;
      }
      bool accepted;
      try {
        accepted = await callback(decision);
      } catch (_) {
        accepted = false;
      }
      if (!mounted) return;
      if (accepted && widget.identity == identity) _acceptedFor = identity;
      if (generation != _generation) return;
      if (accepted) {
        // Keep this item locked until the owner supplies a new identity.
        _acceptedFor = widget.identity;
      } else {
        setState(() => _failed = true);
        await _animate(Offset.zero, 'snapBackMs');
      }
    } finally {
      if (mounted) {
        setState(() => _pending = false);
        widget.onActivityChanged?.call(false);
      }
    }
  }

  void _decodedFrame(bool success) {
    final generation = _generation;
    final bytes = widget.bytes;
    if (_decoded == success && _decodeFailed == !success) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          generation != _generation ||
          !identical(bytes, widget.bytes)) {
        return;
      }
      if (_decoded == success && _decodeFailed == !success) return;
      setState(() {
        _decoded = success;
        _decodeFailed = !success;
      });
    });
  }

  @override
  void dispose() {
    _generation++;
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = GalleryLocalizations.of(context);
    final keep = !_pending && _eligible(SwipeDecision.keep);
    final candidate = !_pending && _eligible(SwipeDecision.candidate);
    final actions = <CustomSemanticsAction, VoidCallback>{
      if (keep)
        CustomSemanticsAction(label: l10n.swpAction1): () =>
            _decide(SwipeDecision.keep),
      if (candidate)
        CustomSemanticsAction(label: l10n.swpAction2): () =>
            _decide(SwipeDecision.candidate),
    };
    Widget fallback() => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const ExcludeSemantics(child: Icon(Icons.image_not_supported_outlined)),
        Text(l10n.photoPreviewUnavailable, textAlign: TextAlign.center),
      ],
    );
    final image = widget.loading
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GalleryLoadingIndicator(label: l10n.photoPreviewLoading),
              Text(l10n.photoPreviewLoading),
            ],
          )
        : widget.bytes == null
        ? fallback()
        : Image.memory(
            widget.bytes!,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: false,
            semanticLabel: l10n.photoPreviewLabel,
            frameBuilder: (_, child, frame, synchronous) {
              if (frame != null || synchronous) {
                _decodedFrame(true);
                return child;
              }
              return GalleryLoadingIndicator(label: l10n.photoPreviewLoading);
            },
            errorBuilder: (_, _, _) {
              _decodedFrame(false);
              return fallback();
            },
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            _width = constraints.maxWidth;
            final ratio = widget.aspectRatio.isFinite && widget.aspectRatio > 0
                ? widget.aspectRatio
                : 1;
            final height =
                widget.height ?? (_width / ratio).clamp(180.0, 440.0);
            final surface = Semantics(
              customSemanticsActions: actions,
              child: GestureDetector(
                key: const ValueKey('swipe-gesture'),
                excludeFromSemantics: true,
                dragStartBehavior: DragStartBehavior.down,
                onHorizontalDragStart: keep || candidate
                    ? (details) {
                        if (_pending) return;
                        _origin = details.globalPosition;
                        setState(() {
                          _dx = _dy = 0;
                        });
                      }
                    : null,
                onHorizontalDragUpdate: keep || candidate
                    ? (details) {
                        if (_pending || _origin == null) return;
                        setState(() {
                          _dx = details.globalPosition.dx - _origin!.dx;
                          _dy = details.globalPosition.dy - _origin!.dy;
                        });
                      }
                    : null,
                onHorizontalDragCancel: keep || candidate
                    ? () {
                        _origin = null;
                        _return();
                      }
                    : null,
                onHorizontalDragEnd: keep || candidate
                    ? (details) {
                        if (_pending || _origin == null) return;
                        _origin = null;
                        final decision = _dx > 0
                            ? SwipeDecision.keep
                            : SwipeDecision.candidate;
                        if (SwipeMotion.accepts(
                              dx: _dx,
                              dy: _dy,
                              velocity: details.primaryVelocity ?? 0,
                              width: _width,
                            ) &&
                            _eligible(decision)) {
                          _decide(decision);
                        } else {
                          _return();
                        }
                      }
                    : null,
                child: SizedBox(
                  height: height,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: GalleryPalette.of(context)['photoBackdrop'],
                          borderRadius: BorderRadius.circular(
                            GalleryLayout.cardRadius,
                          ),
                        ),
                      ),
                      Transform.translate(
                        key: const ValueKey('swipe-photo-motion'),
                        offset: Offset(_dx, _dy),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            GalleryLayout.cardRadius,
                          ),
                          child: Center(child: image),
                        ),
                      ),
                      if (_origin != null && _dx != 0)
                        Align(
                          alignment: Alignment.topCenter,
                          child: GalleryNotice(
                            message: _dx > 0
                                ? l10n.swpAction1
                                : widget.candidateAllowed
                                ? l10n.swpAction2
                                : l10n.swipeProtected,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
            return CallbackShortcuts(
              bindings: {
                if (keep)
                  const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                      _decide(SwipeDecision.keep),
                if (candidate)
                  const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                      _decide(SwipeDecision.candidate),
              },
              child: Focus(
                debugLabel: 'Photo decision',
                child: Builder(
                  builder: (context) => DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        GalleryLayout.cardRadius,
                      ),
                      border: Focus.of(context).hasFocus
                          ? Border.all(
                              color: GalleryPalette.of(context)['focus'],
                              width: 2,
                            )
                          : null,
                    ),
                    child: surface,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        Row(
          key: const ValueKey('swipe-actions'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SwipeActionButton(
                key: const ValueKey('swipe-candidate-action'),
                label: l10n.swpAction2,
                icon: Icons.delete_outline,
                backgroundRole: 'error',
                foregroundRole: 'onError',
                onPressed: candidate
                    ? () => _decide(SwipeDecision.candidate)
                    : null,
              ),
            ),
            if (widget.centerAction != null) ...[
              const SizedBox(width: 8),
              Expanded(child: widget.centerAction!),
            ],
            const SizedBox(width: 8),
            Expanded(
              child: SwipeActionButton(
                key: const ValueKey('swipe-keep-action'),
                label: l10n.swpAction1,
                icon: Icons.check,
                backgroundRole: 'keep',
                foregroundRole: 'onKeep',
                onPressed: keep ? () => _decide(SwipeDecision.keep) : null,
              ),
            ),
          ],
        ),
        if (!widget.loading && (widget.bytes == null || _decodeFailed)) ...[
          SizedBox(height: GalleryLayout.controlGap),
          GalleryAction(
            label: l10n.galleryPreviewRetry,
            onPressed: widget.onRetry,
            kind: GalleryActionKind.secondary,
          ),
        ],
        if (_pending || _failed)
          Padding(
            padding: EdgeInsets.only(top: GalleryLayout.controlGap),
            child: GalleryNotice(
              message: _failed ? l10n.swipeDecisionError : l10n.swipeBusy,
              kind: _failed ? GalleryNoticeKind.error : GalleryNoticeKind.info,
            ),
          ),
      ],
    );
  }
}
