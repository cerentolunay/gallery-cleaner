import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/settings/domain/app_preferences.dart';
import 'package:gallery_cleaner/features/settings/preferences_providers.dart';

import 'support/controlled_preferences_repository.dart';

void main() {
  for (final oldSucceeded in [false, true]) {
    test(
      'replacement loads independently and fences late old save success=$oldSucceeded',
      () async {
        const initial = AppPreferences(language: AppLanguage.tr);
        const stale = AppPreferences(
          theme: AppTheme.dark,
          language: AppLanguage.tr,
        );
        const fresh = AppPreferences(
          theme: AppTheme.light,
          language: AppLanguage.en,
          welcomeCompleted: true,
        );
        final first = ControlledPreferencesRepository()..value = initial;
        final second = ControlledPreferencesRepository()..value = fresh;
        final pending = Completer<Result<AppPreferences>>(),
            entered = Completer<void>();
        final container = ProviderContainer(
          overrides: [preferencesRepositoryProvider.overrideWithValue(first)],
        );
        addTearDown(container.dispose);
        final published = <AppPreferences?>[];
        final subscription = container.listen(
          preferencesControllerProvider,
          (_, next) => published.add(next.value),
        );
        addTearDown(subscription.close);
        final originalController = container.read(
          preferencesControllerProvider.notifier,
        );
        expect(await originalController.load(), isTrue);
        first.onTheme = (_) {
          entered.complete();
          return pending.future;
        };
        final oldSave = originalController.setTheme(AppTheme.dark);
        final oldQueuedWrite = originalController.setLanguage(AppLanguage.en);
        await entered.future;
        try {
          container.updateOverrides([
            preferencesRepositoryProvider.overrideWithValue(second),
          ]);
          container.read(preferencesControllerProvider);
          await container.pump();
          // A hung old repository must not prevent the replacement's load. This
          // assertion deliberately precedes completion of the old request.
          expect(second.reads, greaterThan(0));
          expect(container.read(preferencesControllerProvider).value, fresh);
          expect(first.languages, 0);
          expect(second.languages, 0);
        } finally {
          pending.complete(
            oldSucceeded
                ? const Success(stale)
                : const Failed(Failure.storageUnavailable),
          );
        }
        expect(await oldSave, isFalse);
        expect(await oldQueuedWrite, isFalse);
        await container.pump();
        final current = container.read(preferencesControllerProvider);
        expect(current.value, fresh);
        expect(current.failure, isNull);
        expect(current.problem, isNull);
        expect(published, isNot(contains(stale)));
        expect(first.themes, 1);
        expect(first.languages, 0);
        expect(second.themes, 0);
        expect(second.languages, 0);
      },
    );
  }

  test(
    'late initial read cannot delay or replace a newer repository load',
    () async {
      const stale = AppPreferences(
        theme: AppTheme.dark,
        language: AppLanguage.tr,
      );
      const fresh = AppPreferences(
        theme: AppTheme.light,
        language: AppLanguage.en,
      );
      final pending = Completer<Result<AppPreferences>>(),
          entered = Completer<void>();
      final first = ControlledReadPreferences(() {
        entered.complete();
        return pending.future;
      });
      final second = ControlledPreferencesRepository()..value = fresh;
      final container = ProviderContainer(
        overrides: [preferencesRepositoryProvider.overrideWithValue(first)],
      );
      addTearDown(container.dispose);
      final published = <AppPreferences?>[];
      final subscription = container.listen(
        preferencesControllerProvider,
        (_, next) => published.add(next.value),
      );
      addTearDown(subscription.close);
      await entered.future;
      try {
        container.updateOverrides([
          preferencesRepositoryProvider.overrideWithValue(second),
        ]);
        container.read(preferencesControllerProvider);
        await container.pump();
        expect(container.read(preferencesControllerProvider).value, fresh);
        expect(second.reads, greaterThan(0));
      } finally {
        pending.complete(const Success(stale));
      }
      await container.pump();
      expect(container.read(preferencesControllerProvider).value, fresh);
      expect(published, isNot(contains(stale)));
    },
  );

  test(
    'a rejected queued theme write does not poison later language and welcome patches',
    () async {
      final repository = ControlledPreferencesRepository()
        ..value = const AppPreferences(
          theme: AppTheme.light,
          language: AppLanguage.tr,
        );
      final pending = Completer<Result<AppPreferences>>(),
          entered = Completer<void>();
      final container = ProviderContainer(
        overrides: [
          preferencesRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final controller = container.read(preferencesControllerProvider.notifier);
      expect(await controller.load(), isTrue);
      repository.onTheme = (_) {
        entered.complete();
        return pending.future;
      };
      final theme = controller.setTheme(AppTheme.dark);
      final language = controller.setLanguage(AppLanguage.en);
      final welcome = controller.markWelcomeComplete();
      await entered.future;
      expect(repository.languages, 0);
      expect(repository.welcomes, 0);
      pending.complete(const Failed(Failure.storageUnavailable));
      expect(await theme, isFalse);
      expect(await language, isTrue);
      expect(await welcome, isTrue);
      expect(
        container.read(preferencesControllerProvider).value,
        const AppPreferences(
          theme: AppTheme.light,
          language: AppLanguage.en,
          welcomeCompleted: true,
        ),
      );
      expect(repository.themes, 1);
      expect(repository.languages, 1);
      expect(repository.welcomes, 1);
      expect(container.read(preferencesControllerProvider).failure, isNull);
    },
  );
}

class ControlledReadPreferences extends ControlledPreferencesRepository {
  ControlledReadPreferences(this.onRead);
  final Future<Result<AppPreferences>> Function() onRead;
  @override
  Future<Result<AppPreferences>> read() {
    reads++;
    return onRead();
  }
}
