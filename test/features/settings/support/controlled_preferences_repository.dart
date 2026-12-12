import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/settings/domain/app_preferences.dart';
import 'package:gallery_cleaner/features/settings/domain/preferences_repository.dart';

class ControlledPreferencesRepository implements PreferencesRepository {
  AppPreferences value = const AppPreferences();
  bool failRead = false, failWrite = false;
  int reads = 0, themes = 0, languages = 0, welcomes = 0;
  Future<Result<AppPreferences>> Function(AppTheme)? onTheme;
  @override
  Future<Result<AppPreferences>> read() async {
    reads++;
    return failRead ? const Failed(Failure.storageUnavailable) : Success(value);
  }

  @override
  Future<Result<AppPreferences>> setTheme(AppTheme theme) async {
    themes++;
    final result = onTheme != null
        ? await onTheme!(theme)
        : failWrite
        ? const Failed<AppPreferences>(Failure.storageUnavailable)
        : Success(value.copyWith(theme: theme));
    if (result is Success<AppPreferences>) value = result.value;
    return result;
  }

  @override
  Future<Result<AppPreferences>> setLanguage(AppLanguage language) async {
    languages++;
    if (failWrite) return const Failed(Failure.storageUnavailable);
    value = value.copyWith(language: language);
    return Success(value);
  }

  @override
  Future<Result<AppPreferences>> markWelcomeComplete() async {
    welcomes++;
    if (failWrite) return const Failed(Failure.storageUnavailable);
    value = value.copyWith(welcomeCompleted: true);
    return Success(value);
  }
}
