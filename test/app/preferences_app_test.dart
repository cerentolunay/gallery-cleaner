import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/data/preferences_welcome_state_source.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/navigation/launch_controller.dart';
import 'package:gallery_cleaner/app/navigation/launch_state_source.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/trash_execution_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_recovery_providers.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/settings/data/drift_preferences_repository.dart';
import 'package:gallery_cleaner/features/settings/domain/app_preferences.dart';
import 'package:gallery_cleaner/features/settings/domain/preferences_repository.dart';
import 'package:gallery_cleaner/features/settings/preferences_providers.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';

import '../features/gallery/support/fake_gallery_permission_gateway.dart';
import '../features/settings/support/controlled_preferences_repository.dart';

void main() {
  test(
    'welcome adapter persists completion and supplies no session identities',
    () async {
      final repository = ControlledPreferencesRepository();
      final source = PreferencesWelcomeStateSource(preferences: repository);
      expect(
        (await source.load() as Success<LaunchSnapshot>).value.welcomeCompleted,
        isFalse,
      );
      expect(await source.completeWelcome(), isA<Success<void>>());
      final loaded = (await source.load() as Success<LaunchSnapshot>).value;
      expect(loaded.welcomeCompleted, isTrue);
      expect(loaded.resumableSessionId, isNull);
      expect(loaded.unresolvedSessionId, isNull);
      expect(repository.welcomes, 1);
      expect(repository.themes, 0);
      expect(repository.languages, 0);
    },
  );

  test(
    'welcome storage failures and private exceptions never become completion',
    () async {
      final failed = ControlledPreferencesRepository()
        ..failRead = true
        ..failWrite = true;
      final source = PreferencesWelcomeStateSource(preferences: failed);
      expect(await source.load(), isA<Failed<LaunchSnapshot>>());
      expect(await source.completeWelcome(), isA<Failed<void>>());
      final throwing = PreferencesWelcomeStateSource(
        preferences: ThrowingPreferences(),
      );
      expect(await throwing.load(), isA<Failed<LaunchSnapshot>>());
      expect(await throwing.completeWelcome(), isA<Failed<void>>());
      expect(
        await PreferencesWelcomeStateSource(
          preferences: IncompleteWelcomeAcknowledgement(),
        ).completeWelcome(),
        isA<Failed<void>>(),
      );
    },
  );

  testWidgets(
    'saved preferences update the app without replacing its router or pending work lock',
    (tester) async {
      final h = AppearanceHarness();
      addTearDown(h.close);
      await tester.runAsync(() async {
        await h.repository.setTheme(AppTheme.dark);
        await h.repository.setLanguage(AppLanguage.tr);
        await h.repository.markWelcomeComplete();
      });
      await h.open(tester);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
        const Locale('tr'),
      );
      final router = h.container.read(appRouterProvider);
      final path = router.state.uri.toString();
      final lock = h.container.read(trashWorkLockProvider),
          owner = lock.acquire()!;
      try {
        await tester.runAsync(() async {
          await h.container
              .read(preferencesControllerProvider.notifier)
              .setTheme(AppTheme.light);
          await h.container
              .read(preferencesControllerProvider.notifier)
              .setLanguage(AppLanguage.en);
        });
        await h.settle(tester);
        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.themeMode, ThemeMode.light);
        expect(app.locale, const Locale('en'));
        expect(h.container.read(appRouterProvider), same(router));
        expect(router.state.uri.toString(), path);
        expect(h.container.read(trashWorkLockProvider), same(lock));
        expect(lock.busy, isTrue);
        expect(h.permissions.requestCalls, 0);
      } finally {
        lock.release(owner);
      }
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'explicit preview appearance overrides do not rewrite saved preferences',
    (tester) async {
      final h = AppearanceHarness();
      addTearDown(h.close);
      await tester.runAsync(() async {
        await h.repository.setTheme(AppTheme.dark);
        await h.repository.setLanguage(AppLanguage.tr);
        await h.repository.markWelcomeComplete();
      });
      await h.open(
        tester,
        locale: const Locale('en'),
        themeMode: ThemeMode.system,
      );
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.system);
      expect(app.locale, const Locale('en'));
      final saved =
          (await tester.runAsync(h.repository.read) as Success<AppPreferences>)
              .value;
      expect(saved.theme, AppTheme.dark);
      expect(saved.language, AppLanguage.tr);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'initial pending and failed preference reads fall back to system appearance',
    (tester) async {
      final pending = Completer<Result<AppPreferences>>();
      final h = AppearanceHarness(preferences: PendingPreferences(pending));
      addTearDown(h.close);
      await h.open(tester, wait: false);
      var app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.system);
      expect(app.locale, isNull);
      pending.complete(const Failed(Failure.storageUnavailable));
      await h.settle(tester);
      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.system);
      expect(app.locale, isNull);
      expect(h.permissions.requestCalls, 0);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'new app scope restores theme, language and onboarding from reopened SQLite',
    (tester) async {
      final directory = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('gallery-appearance-fixture-'),
      ))!;
      final file = File(
        '${directory.path}${Platform.pathSeparator}preferences.sqlite',
      );
      AppearanceHarness? h;
      try {
        final first = AppearanceHarness(
          database: AppDatabase(NativeDatabase(file)),
        );
        h = first;
        await first.open(tester);
        expect(
          first.container.read(appRouterProvider).state.uri.path,
          '/welcome',
        );
        final welcome = first.container
            .read(launchControllerProvider.notifier)
            .completeWelcome();
        await first.settle(tester);
        await welcome;
        final theme = first.container
            .read(preferencesControllerProvider.notifier)
            .setTheme(AppTheme.dark);
        await first.settle(tester);
        expect(await theme, isTrue);
        final language = first.container
            .read(preferencesControllerProvider.notifier)
            .setLanguage(AppLanguage.tr);
        await first.settle(tester);
        expect(await language, isTrue);
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(first.close);
        final second = AppearanceHarness(
          database: AppDatabase(NativeDatabase(file)),
        );
        h = second;
        await second.open(tester);
        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.themeMode, ThemeMode.dark);
        expect(app.locale, const Locale('tr'));
        expect(
          second.container
              .read(launchControllerProvider)
              .requireValue
              .welcomeCompleted,
          isTrue,
        );
        expect(
          second.container.read(appRouterProvider).state.uri.path,
          '/permission',
        );
        expect(second.permissions.requestCalls, 0);
      } finally {
        await tester.pumpWidget(const SizedBox());
        if (h != null) await tester.runAsync(h.close);
        await tester.runAsync(() async {
          final resolved = Directory(await directory.resolveSymbolicLinks());
          final temp = Directory(
            await Directory.systemTemp.resolveSymbolicLinks(),
          );
          expect(resolved.parent.path, temp.path);
          expect(
            resolved.path.split(Platform.pathSeparator).last,
            startsWith('gallery-appearance-fixture-'),
          );
          await resolved.delete(recursive: true);
        });
      }
    },
  );
}

class AppearanceHarness {
  AppearanceHarness({AppDatabase? database, PreferencesRepository? preferences})
    : database = database ?? AppDatabase(NativeDatabase.memory()) {
    repository =
        preferences ?? DriftPreferencesRepository(database: this.database);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(this.database),
        preferencesRepositoryProvider.overrideWithValue(repository),
        launchStateSourceProvider.overrideWithValue(
          PreferencesWelcomeStateSource(preferences: repository),
        ),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
      ],
    );
  }
  final AppDatabase database;
  late final PreferencesRepository repository;
  late final ProviderContainer container;
  final permissions = FakeGalleryPermissionGateway()
    ..access = accessFor(PermissionState.denied);
  bool _closed = false;

  Future<void> open(
    WidgetTester tester, {
    Locale? locale,
    ThemeMode? themeMode,
    bool wait = true,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: GalleryCleanerApp(locale: locale, themeMode: themeMode),
      ),
    );
    if (wait) {
      await settle(tester);
    } else {
      await tester.pump();
    }
  }

  Future<void> settle(WidgetTester tester) async {
    for (var attempt = 0; attempt < 100; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 10));
      final preferences = container.read(preferencesControllerProvider);
      if (!preferences.loading &&
          !preferences.saving &&
          !container.read(launchControllerProvider).isLoading &&
          !container.read(trashRecoveryControllerProvider).busy) {
        await tester.pumpAndSettle();
        return;
      }
    }
    throw StateError('Synthetic app startup did not settle');
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    container.dispose();
    await database.close();
  }
}

class PendingPreferences extends ControlledPreferencesRepository {
  PendingPreferences(this.pending);
  final Completer<Result<AppPreferences>> pending;
  @override
  Future<Result<AppPreferences>> read() => pending.future;
}

class ThrowingPreferences extends ControlledPreferencesRepository {
  @override
  Future<Result<AppPreferences>> read() async =>
      throw StateError('private-preference-path');
  @override
  Future<Result<AppPreferences>> markWelcomeComplete() async =>
      throw StateError('private-preference-path');
}

class IncompleteWelcomeAcknowledgement extends ControlledPreferencesRepository {
  @override
  Future<Result<AppPreferences>> markWelcomeComplete() async =>
      const Success(AppPreferences());
}
