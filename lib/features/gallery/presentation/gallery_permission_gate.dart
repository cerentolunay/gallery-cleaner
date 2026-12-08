import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/gallery_permission_controller.dart';
import '../gallery_permission_providers.dart';

typedef PermissionStateBuilder =
    Widget Function(BuildContext context, GalleryPermissionViewState state);

/// Behavior-only gate: no product layout, copy, colors, or navigation choices.
/// Mount once around a permission-dependent gallery surface.
class GalleryPermissionGate extends ConsumerStatefulWidget {
  const GalleryPermissionGate({
    required this.accessibleBuilder,
    required this.blockedBuilder,
    super.key,
  });

  final PermissionStateBuilder accessibleBuilder;
  final PermissionStateBuilder blockedBuilder;

  @override
  ConsumerState<GalleryPermissionGate> createState() =>
      _GalleryPermissionGateState();
}

class _GalleryPermissionGateState extends ConsumerState<GalleryPermissionGate>
    with WidgetsBindingObserver {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _started = true);
      final controller = ref.read(galleryPermissionProvider.notifier);
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (lifecycle == null || lifecycle == AppLifecycleState.resumed) {
        unawaited(controller.resume());
      } else {
        controller.suspend();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = ref.read(galleryPermissionProvider.notifier);
    if (state == AppLifecycleState.resumed) {
      unawaited(controller.resume());
    } else {
      // Also fail closed while inactive (for example during a system dialog).
      controller.suspend();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(galleryPermissionProvider);
    if (!_started || !state.canRead) {
      return widget.blockedBuilder(context, state);
    }
    // A refreshed grant remounts permission-dependent local widget state.
    // ENG-09 readers must also observe revision and discard stale requests.
    return KeyedSubtree(
      key: ValueKey(state.revision),
      child: widget.accessibleBuilder(context, state),
    );
  }
}
