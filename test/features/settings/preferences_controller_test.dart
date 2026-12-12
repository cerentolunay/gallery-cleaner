import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/settings/application/preferences_controller.dart';
import 'package:gallery_cleaner/features/settings/domain/app_preferences.dart';
import 'package:gallery_cleaner/features/settings/preferences_providers.dart';

import 'support/controlled_preferences_repository.dart';

void main() {
  Future<ProviderContainer> scope(
    ControlledPreferencesRepository repository,
  ) async {
    final container = ProviderContainer(
      overrides: [preferencesRepositoryProvider.overrideWithValue(repository)],
    );
    container.read(preferencesControllerProvider);
    await Future<void>.delayed(Duration.zero);
    return container;
  }

  test(
    'startup load failure has no fabricated committed preferences and can retry',
    () async {
      final repository = ControlledPreferencesRepository()..failRead = true;
      final container = await scope(repository);
      addTearDown(container.dispose);
      expect(container.read(preferencesControllerProvider).value, isNull);
      expect(
        container.read(preferencesControllerProvider).problem,
        PreferencesProblem.loadFailed,
      );
      repository.failRead = false;
      expect(
        await container.read(preferencesControllerProvider.notifier).load(),
        isTrue,
      );
      expect(
        container.read(preferencesControllerProvider).value,
        const AppPreferences(),
      );
    },
  );

  test(
    'pending save keeps committed theme and serializes a later language patch',
    () async {
      final repository = ControlledPreferencesRepository();
      final pending = Completer<Result<AppPreferences>>();
      repository.onTheme = (_) => pending.future;
      final container = await scope(repository);
      addTearDown(container.dispose);
      final controller = container.read(preferencesControllerProvider.notifier);
      final theme = controller.setTheme(AppTheme.dark);
      final language = controller.setLanguage(AppLanguage.en);
      await Future<void>.delayed(Duration.zero);
      expect(repository.themes, 1);
      expect(repository.languages, 0);
      expect(container.read(preferencesControllerProvider).saving, isTrue);
      expect(
        container.read(preferencesControllerProvider).value?.theme,
        AppTheme.system,
      );
      pending.complete(const Success(AppPreferences(theme: AppTheme.dark)));
      expect(await theme, isTrue);
      expect(await language, isTrue);
      expect(
        container.read(preferencesControllerProvider).value,
        const AppPreferences(theme: AppTheme.dark, language: AppLanguage.en),
      );
    },
  );

  test(
    'failed save preserves appearance and retry reads without repeating write',
    () async {
      final repository = ControlledPreferencesRepository()
        ..value = const AppPreferences(
          theme: AppTheme.light,
          language: AppLanguage.tr,
        )
        ..failWrite = true;
      final container = await scope(repository);
      addTearDown(container.dispose);
      final controller = container.read(preferencesControllerProvider.notifier);
      expect(await controller.setTheme(AppTheme.dark), isFalse);
      final state = container.read(preferencesControllerProvider);
      expect(state.value, repository.value);
      expect(state.problem, PreferencesProblem.saveFailed);
      expect(state.failure, Failure.storageUnavailable);
      expect(await controller.load(), isTrue);
      expect(repository.themes, 1);
      expect(
        container.read(preferencesControllerProvider).value?.theme,
        AppTheme.light,
      );
    },
  );

  test(
    'welcome completion persists only on successful acknowledgement',
    () async {
      final repository = ControlledPreferencesRepository()..failWrite = true;
      final container = await scope(repository);
      addTearDown(container.dispose);
      final controller = container.read(preferencesControllerProvider.notifier);
      expect(await controller.markWelcomeComplete(), isFalse);
      expect(
        container.read(preferencesControllerProvider).value?.welcomeCompleted,
        isFalse,
      );
      repository.failWrite = false;
      expect(await controller.markWelcomeComplete(), isTrue);
      expect(
        container.read(preferencesControllerProvider).value?.welcomeCompleted,
        isTrue,
      );
    },
  );

  test('late save after scope disposal cannot publish state', () async {
    final repository = ControlledPreferencesRepository();
    final pending = Completer<Result<AppPreferences>>();
    repository.onTheme = (_) => pending.future;
    final container = await scope(repository);
    final save = container
        .read(preferencesControllerProvider.notifier)
        .setTheme(AppTheme.dark);
    await Future<void>.delayed(Duration.zero);
    container.dispose();
    pending.complete(const Success(AppPreferences(theme: AppTheme.dark)));
    expect(await save, isFalse);
  });
}
