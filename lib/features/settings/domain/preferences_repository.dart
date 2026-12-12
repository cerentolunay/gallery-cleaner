import '../../../core/result.dart';
import 'app_preferences.dart';

abstract interface class PreferencesRepository {
  Future<Result<AppPreferences>> read();

  /// Patches just this preference; unrelated values are never overwritten.
  Future<Result<AppPreferences>> setTheme(AppTheme theme);
  Future<Result<AppPreferences>> setLanguage(AppLanguage language);

  /// Monotonic and idempotent. There is deliberately no reset operation.
  Future<Result<AppPreferences>> markWelcomeComplete();
}
