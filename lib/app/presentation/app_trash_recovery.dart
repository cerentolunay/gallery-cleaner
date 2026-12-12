import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/cleaning/trash_recovery_providers.dart';

/// Startup and foreground observation only. Live OS requests own a shared lock,
/// so returning from their system dialog cannot recover their journal early.
class AppTrashRecovery extends ConsumerStatefulWidget {
  const AppTrashRecovery({required this.child, super.key});
  final Widget child;
  @override
  ConsumerState<AppTrashRecovery> createState() => _AppTrashRecoveryState();
}

class _AppTrashRecoveryState extends ConsumerState<AppTrashRecovery>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _check();
    });
  }

  void _check() {
    ref.read(trashRecoveryControllerProvider.notifier).check();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  @override
  Widget build(BuildContext context) => widget.child;
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
