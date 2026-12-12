import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/settings/data/drift_preferences_repository.dart';
import 'package:gallery_cleaner/features/settings/domain/app_preferences.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';

void main() {
  late AppDatabase database;
  late DriftPreferencesRepository repository;
  var closed = false;
  setUp(() {
    closed = false;
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftPreferencesRepository(database: database);
  });
  tearDown(() async {
    if (!closed) await database.close();
  });

  Future<AppPreferences> read() async =>
      (await repository.read() as Success<AppPreferences>).value;
  Future<void> seed(String key, String value) => database
      .into(database.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value))
      .then((_) {});

  test(
    'default settings keep system appearance and device language, onboarding incomplete',
    () async {
      expect(await read(), const AppPreferences());
      expect(AppLanguage.system.code, isNull);
      expect(AppLanguage.tr.code, 'tr');
      expect(AppLanguage.en.code, 'en');
      expect(await database.select(database.settings).get(), isEmpty);
    },
  );

  test(
    'malformed and future-version values use safe defaults without repairing or removing rows',
    () async {
      await seed(DriftPreferencesRepository.themeKey, 'DARK');
      await seed(DriftPreferencesRepository.languageKey, 'de');
      await seed(DriftPreferencesRepository.welcomeKey, 'yes');
      await seed('preferences.v2.theme', 'future-value');
      await seed('unrelated.fixture', 'keep-me');
      expect(await read(), const AppPreferences());
      final values = {
        for (final row in await database.select(database.settings).get())
          row.key: row.value,
      };
      expect(values[DriftPreferencesRepository.themeKey], 'DARK');
      expect(values[DriftPreferencesRepository.languageKey], 'de');
      expect(values[DriftPreferencesRepository.welcomeKey], 'yes');
      expect(values['preferences.v2.theme'], 'future-value');
      expect(values['unrelated.fixture'], 'keep-me');
    },
  );

  test(
    'concurrent independent patches preserve all fields and unknown keys',
    () async {
      await seed('unrelated.fixture', 'keep-me');
      final results = await Future.wait([
        repository.setTheme(AppTheme.dark),
        repository.setLanguage(AppLanguage.tr),
        repository.markWelcomeComplete(),
      ]);
      expect(results, everyElement(isA<Success<AppPreferences>>()));
      expect(
        await read(),
        const AppPreferences(
          theme: AppTheme.dark,
          language: AppLanguage.tr,
          welcomeCompleted: true,
        ),
      );
      expect(
        (await database.select(database.settings).get())
            .singleWhere((row) => row.key == 'unrelated.fixture')
            .value,
        'keep-me',
      );
    },
  );

  test(
    'separate repository instances patch keys without restoring stale fields',
    () async {
      final second = DriftPreferencesRepository(database: database);
      await second.read();
      await repository.setTheme(AppTheme.light);
      await second.setLanguage(AppLanguage.en);
      expect(
        await read(),
        const AppPreferences(theme: AppTheme.light, language: AppLanguage.en),
      );
    },
  );

  test(
    'welcome completion is monotonic, idempotent, and preserved by later preferences',
    () async {
      expect(
        await repository.markWelcomeComplete(),
        isA<Success<AppPreferences>>(),
      );
      await database.customStatement(
        "CREATE TEMP TRIGGER fixture_welcome_rewrite BEFORE UPDATE ON settings WHEN OLD.key='${DriftPreferencesRepository.welcomeKey}' BEGIN SELECT RAISE(ABORT,'fixture duplicate write'); END",
      );
      expect(
        await repository.markWelcomeComplete(),
        isA<Success<AppPreferences>>(),
      );
      await repository.setTheme(AppTheme.dark);
      await repository.setLanguage(AppLanguage.en);
      expect((await read()).welcomeCompleted, isTrue);
    },
  );

  test(
    'rejected SQLite write reports storage failure and preserves committed choices',
    () async {
      await repository.setTheme(AppTheme.light);
      await repository.setLanguage(AppLanguage.tr);
      await database.customStatement(
        "CREATE TEMP TRIGGER fixture_reject_theme BEFORE UPDATE ON settings WHEN OLD.key='${DriftPreferencesRepository.themeKey}' BEGIN SELECT RAISE(ABORT,'fixture write failure'); END",
      );
      final result = await repository.setTheme(AppTheme.dark);
      expect(
        (result as Failed<AppPreferences>).failure,
        Failure.storageUnavailable,
      );
      expect(
        await read(),
        const AppPreferences(theme: AppTheme.light, language: AppLanguage.tr),
      );
      // One failed queued action does not poison independent later writes.
      expect(
        await repository.setLanguage(AppLanguage.en),
        isA<Success<AppPreferences>>(),
      );
      expect(
        await read(),
        const AppPreferences(theme: AppTheme.light, language: AppLanguage.en),
      );
    },
  );

  test(
    'closed database reads and writes report failure without invented success',
    () async {
      await database.customSelect('SELECT 1').get();
      await database.close();
      closed = true;
      expect(await repository.read(), isA<Failed<AppPreferences>>());
      expect(
        await repository.setTheme(AppTheme.dark),
        isA<Failed<AppPreferences>>(),
      );
      expect(
        await repository.markWelcomeComplete(),
        isA<Failed<AppPreferences>>(),
      );
    },
  );

  test(
    'theme, language and welcome survive actual SQLite connection reopening',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'gallery-preferences-fixture-',
      );
      final file = File(
        '${directory.path}${Platform.pathSeparator}preferences.sqlite',
      );
      AppDatabase? persistent;
      try {
        persistent = AppDatabase(NativeDatabase(file));
        final first = DriftPreferencesRepository(database: persistent);
        await first.setTheme(AppTheme.dark);
        await first.setLanguage(AppLanguage.en);
        await first.markWelcomeComplete();
        await persistent.close();
        persistent = AppDatabase(NativeDatabase(file));
        final next = DriftPreferencesRepository(database: persistent);
        expect(
          (await next.read() as Success<AppPreferences>).value,
          const AppPreferences(
            theme: AppTheme.dark,
            language: AppLanguage.en,
            welcomeCompleted: true,
          ),
        );
      } finally {
        await persistent?.close();
        final resolved = Directory(await directory.resolveSymbolicLinks());
        final temp = Directory(
          await Directory.systemTemp.resolveSymbolicLinks(),
        );
        expect(resolved.parent.path, temp.path);
        expect(
          resolved.path.split(Platform.pathSeparator).last,
          startsWith('gallery-preferences-fixture-'),
        );
        await resolved.delete(recursive: true);
      }
    },
  );
}
