import '../../core/result.dart';
import '../../features/settings/domain/app_preferences.dart';
import '../../features/settings/domain/preferences_repository.dart';
import '../navigation/launch_state_source.dart';

/// Durable onboarding only. The outer startup projection owns session discovery;
/// this adapter neither invents session IDs nor reads the gallery.
final class PreferencesWelcomeStateSource implements LaunchStateSource {
  const PreferencesWelcomeStateSource({required this.preferences});
  final PreferencesRepository preferences;

  @override
  Future<Result<LaunchSnapshot>> load() async {
    try {
      final result = await preferences.read();
      return switch (result) {
        Success<AppPreferences>(:final value) => Success(
          LaunchSnapshot(welcomeCompleted: value.welcomeCompleted),
        ),
        Failed<AppPreferences>(:final failure) => Failed(failure),
      };
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  @override
  Future<Result<void>> completeWelcome() async {
    try {
      final result = await preferences.markWelcomeComplete();
      return switch (result) {
        Success<AppPreferences>(:final value) =>
          value.welcomeCompleted
              ? const Success(null)
              : const Failed(Failure.storageUnavailable),
        Failed<AppPreferences>(:final failure) => Failed(failure),
      };
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }
}
