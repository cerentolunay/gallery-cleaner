import '../../../core/result.dart';
import '../../../infrastructure/database/app_database.dart';
import '../domain/app_preferences.dart';
import '../domain/preferences_repository.dart';

/// Versioned settings keys fit the existing frozen v1 key/value table.
/// Unknown keys and malformed values are retained until explicitly replaced.
final class DriftPreferencesRepository implements PreferencesRepository {
  DriftPreferencesRepository({required this.database});
  final AppDatabase database;
  static const themeKey = 'preferences.v1.theme';
  static const languageKey = 'preferences.v1.language';
  static const welcomeKey = 'preferences.v1.welcomeCompleted';
  Future<void> _tail = Future.value();

  @override
  Future<Result<AppPreferences>> read() => _serial(_read);

  @override
  Future<Result<AppPreferences>> setTheme(AppTheme theme) =>
      _write(themeKey, theme.name);

  @override
  Future<Result<AppPreferences>> setLanguage(AppLanguage language) =>
      _write(languageKey, language.name);

  @override
  Future<Result<AppPreferences>> markWelcomeComplete() =>
      _write(welcomeKey, 'true');

  Future<Result<AppPreferences>> _write(String key, String value) => _serial(
    () => database.transaction(() async {
      final previous = await (database.select(
        database.settings,
      )..where((row) => row.key.equals(key))).getSingleOrNull();
      if (previous?.value != value) {
        await database
            .into(database.settings)
            .insertOnConflictUpdate(
              SettingsCompanion.insert(key: key, value: value),
            );
      }
      return _read();
    }),
  );

  Future<AppPreferences> _read() async {
    final rows = await (database.select(
      database.settings,
    )..where((row) => row.key.isIn([themeKey, languageKey, welcomeKey]))).get();
    final values = {for (final row in rows) row.key: row.value};
    return AppPreferences(
      theme:
          AppTheme.values
              .where((value) => value.name == values[themeKey])
              .firstOrNull ??
          AppTheme.system,
      language:
          AppLanguage.values
              .where((value) => value.name == values[languageKey])
              .firstOrNull ??
          AppLanguage.system,
      welcomeCompleted: values[welcomeKey] == 'true',
    );
  }

  Future<Result<AppPreferences>> _serial(
    Future<AppPreferences> Function() action,
  ) {
    final next = _tail.then((_) async {
      try {
        return Success(await action());
      } catch (_) {
        return const Failed<AppPreferences>(Failure.storageUnavailable);
      }
    });
    _tail = next.then<void>((_) {});
    return next;
  }
}
