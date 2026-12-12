import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/result.dart';
import '../database_providers.dart';
import '../data/drift_launch_state_source.dart';
import '../data/preferences_welcome_state_source.dart';
import '../../features/settings/preferences_providers.dart';
import '../../features/cleaning/trash_recovery_providers.dart';
import 'launch_state_source.dart';

final welcomeStateSourceProvider = Provider<LaunchStateSource>(
  (ref) => PreferencesWelcomeStateSource(
    preferences: ref.watch(preferencesRepositoryProvider),
  ),
);
final launchStateSourceProvider = Provider<LaunchStateSource>(
  (ref) => DriftLaunchStateSource(
    database: ref.watch(appDatabaseProvider),
    welcome: ref.watch(welcomeStateSourceProvider),
  ),
);
final launchControllerProvider =
    AsyncNotifierProvider<LaunchController, LaunchSnapshot>(
      LaunchController.new,
    );

class LaunchController extends AsyncNotifier<LaunchSnapshot> {
  int _generation = 0;
  @override
  Future<LaunchSnapshot> build() {
    _generation++;
    ref.onDispose(() => _generation++);
    ref.listen(trashRecoveryControllerProvider, (before, after) {
      if (after.checked &&
          !after.busy &&
          (after.report?.recovered ?? 0) > 0 &&
          !identical(before?.report, after.report)) {
        ref.invalidateSelf();
      }
    });
    return _load(ref.watch(launchStateSourceProvider));
  }

  Future<LaunchSnapshot> _load(LaunchStateSource source) async {
    try {
      final result = await source.load();
      return switch (result) {
        Success<LaunchSnapshot>(:final value) => value,
        Failed<LaunchSnapshot>() => throw StateError('Startup unavailable'),
      };
    } catch (_) {
      throw StateError('Startup unavailable');
    }
  }

  void retry() => ref.invalidateSelf();

  Future<void> completeWelcome() async {
    if (state.isLoading ||
        state.hasError ||
        state.requireValue.welcomeCompleted) {
      return;
    }
    final generation = ++_generation;
    final source = ref.read(launchStateSourceProvider);
    state = const AsyncLoading();
    try {
      final result = await source.completeWelcome();
      if (result is Failed<void>) throw StateError('Startup unavailable');
      final snapshot = await _load(source);
      if (ref.mounted && generation == _generation) state = AsyncData(snapshot);
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        state = AsyncError(StateError('Startup unavailable'), StackTrace.empty);
      }
    }
  }
}
