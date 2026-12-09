import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/gallery/gallery_permission_providers.dart';

/// Keeps the existing permission controller fresh without remounting Navigator
/// when an access revision changes. Media surfaces independently observe access.
class AppPermissionLifecycle extends ConsumerStatefulWidget {
  const AppPermissionLifecycle({required this.child, super.key});
  final Widget child;
  @override
  ConsumerState<AppPermissionLifecycle> createState() =>
      _AppPermissionLifecycleState();
}

class _AppPermissionLifecycleState extends ConsumerState<AppPermissionLifecycle>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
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
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    final controller = ref.read(galleryPermissionProvider.notifier);
    if (lifecycle == AppLifecycleState.resumed) {
      unawaited(controller.resume());
    } else {
      controller.suspend();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
