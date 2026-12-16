import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/settings/domain/app_preferences.dart';
import 'package:gallery_cleaner/features/settings/preferences_providers.dart';
import 'package:gallery_cleaner/features/settings/presentation/settings_screen.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import 'support/controlled_preferences_repository.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    await loader.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  Future<ProviderContainer> mount(
    WidgetTester tester,
    ControlledPreferencesRepository repository, {
    String locale = 'en',
    ThemeMode mode = ThemeMode.light,
    VoidCallback? onBack,
    VoidCallback? onPermission,
    VoidCallback? onHistory,
  }) async {
    final container = ProviderContainer(
      overrides: [preferencesRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: GalleryTheme.light,
          darkTheme: GalleryTheme.dark,
          themeMode: mode,
          locale: Locale(locale),
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          home: SettingsScreen(
            onBack: onBack ?? () {},
            onPermission: onPermission ?? () {},
            onHistory: onHistory,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  GalleryLocalizations strings(WidgetTester tester) =>
      GalleryLocalizations.of(tester.element(find.byType(SettingsScreen)));

  Future<void> openPreference(WidgetTester tester, String key) async {
    final row = find.byKey(ValueKey(key));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  Future<void> closeSheet(WidgetTester tester) async {
    await tester.ensureVisible(find.text(strings(tester).commonClose));
    await tester.tap(find.text(strings(tester).commonClose));
    await tester.pumpAndSettle();
  }

  for (final locale in ['en', 'tr']) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        '$locale $mode settings fit 320px at 200 percent and expose labeled preferences',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final semantics = tester.ensureSemantics();
          final repository = ControlledPreferencesRepository();
          await mount(tester, repository, locale: locale, mode: mode);
          final l10n = strings(tester);
          expect(find.text(l10n.settingsTheme), findsOneWidget);
          expect(find.byType(Card), findsNothing);
          expect(find.byType(RadioListTile<AppTheme>), findsNothing);
          await openPreference(tester, 'settings-theme');
          expect(find.byType(RadioListTile<AppTheme>), findsNWidgets(3));
          expect(find.byType(Switch), findsNothing);
          expect(find.byType(Checkbox), findsNothing);
          await tester.ensureVisible(find.text(l10n.themeDark));
          await tester.tap(find.text(l10n.themeDark));
          await tester.pumpAndSettle();
          expect(repository.value.theme, AppTheme.dark);
          await closeSheet(tester);
          await openPreference(tester, 'settings-language');
          expect(find.byType(RadioListTile<AppLanguage>), findsNWidgets(3));
          await tester.ensureVisible(find.text(l10n.settingsLanguageEnglish));
          await tester.tap(find.text(l10n.settingsLanguageEnglish));
          await tester.pumpAndSettle();
          expect(repository.value.language, AppLanguage.en);
          await closeSheet(tester);
          await tester.ensureVisible(find.text(l10n.settingsPrivacyTitle));
          await tester.tap(find.text(l10n.settingsPrivacyTitle));
          await tester.pumpAndSettle();
          expect(find.text(l10n.settingsFavoriteProtection), findsOneWidget);
          await closeSheet(tester);
          await tester.ensureVisible(find.text(l10n.settingsAppData));
          await tester.tap(find.text(l10n.settingsAppData));
          await tester.pumpAndSettle();
          expect(find.text(l10n.settingsHistoryRetention), findsOneWidget);
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          semantics.dispose();
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }

  testWidgets(
    'pending persistence keeps saved selection and disables new preference choices',
    (tester) async {
      final repository = ControlledPreferencesRepository();
      final pending = Completer<Result<AppPreferences>>();
      repository.onTheme = (_) => pending.future;
      final container = await mount(tester, repository);
      final l10n = strings(tester);
      await openPreference(tester, 'settings-theme');
      await tester.tap(find.text(l10n.themeDark));
      await tester.pump();
      expect(
        container.read(preferencesControllerProvider).value?.theme,
        AppTheme.system,
      );
      expect(container.read(preferencesControllerProvider).saving, isTrue);
      expect(
        tester
            .widget<RadioGroup<AppTheme>>(find.byType(RadioGroup<AppTheme>))
            .groupValue,
        AppTheme.system,
      );
      expect(
        tester
            .widgetList<RadioListTile<AppTheme>>(
              find.byType(RadioListTile<AppTheme>),
            )
            .every((tile) => tile.enabled == false),
        isTrue,
      );
      pending.complete(const Success(AppPreferences(theme: AppTheme.dark)));
      await tester.pumpAndSettle();
      expect(
        container.read(preferencesControllerProvider).value?.theme,
        AppTheme.dark,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'failed save leaves committed selection and offers a read-only refresh',
    (tester) async {
      final repository = ControlledPreferencesRepository()..failWrite = true;
      final container = await mount(tester, repository);
      final l10n = strings(tester);
      await openPreference(tester, 'settings-theme');
      await tester.tap(find.text(l10n.themeDark));
      await tester.pumpAndSettle();
      expect(find.text(l10n.settingsSaveError).hitTestable(), findsOneWidget);
      expect(
        container.read(preferencesControllerProvider).value?.theme,
        AppTheme.system,
      );
      await tester.ensureVisible(find.text(l10n.commonRetry).last);
      await tester.tap(find.text(l10n.commonRetry).last);
      await tester.pumpAndSettle();
      expect(repository.themes, 1);
      expect(find.text(l10n.settingsSaveError), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'load failure retries safely; permission and back use application callbacks',
    (tester) async {
      final repository = ControlledPreferencesRepository()..failRead = true;
      var backs = 0, permissions = 0;
      await mount(
        tester,
        repository,
        onBack: () => backs++,
        onPermission: () => permissions++,
      );
      final l10n = strings(tester);
      expect(find.text(l10n.settingsLoadError), findsOneWidget);
      expect(find.byType(RadioListTile<AppTheme>), findsNothing);
      repository.failRead = false;
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('settings-theme')), findsOneWidget);
      await tester.ensureVisible(find.text(l10n.permissionTitle));
      await tester.tap(find.text(l10n.permissionTitle));
      await tester.pumpAndSettle();
      expect(permissions, 1);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(backs, 1);
      expect(repository.themes, 0);
      expect(repository.languages, 0);
      expect(repository.welcomes, 0);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'information rows expose local facts, history callback and working licenses',
    (tester) async {
      final repository = ControlledPreferencesRepository();
      var histories = 0;
      await mount(tester, repository, onHistory: () => histories++);
      final l10n = strings(tester);
      await tester.ensureVisible(find.text(l10n.settingsAppData));
      await tester.tap(find.text(l10n.settingsAppData));
      await tester.pumpAndSettle();
      expect(find.text(l10n.settingsHistoryRetention), findsOneWidget);
      await tester.tap(find.text(l10n.homeHistory));
      await tester.pumpAndSettle();
      expect(histories, 1);
      expect(repository.themes, 0);
      expect(repository.languages, 0);
      await tester.ensureVisible(find.text(l10n.settingsAbout));
      await tester.tap(find.text(l10n.settingsAbout));
      await tester.pumpAndSettle();
      expect(find.text(l10n.settingsAboutBody), findsOneWidget);
      await tester.tap(find.text(l10n.settingsLicenses));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('$mode settings matches the reviewed design', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await mount(tester, ControlledPreferencesRepository(), mode: mode);
      await expectLater(
        find.byType(SettingsScreen),
        matchesGoldenFile('goldens/settings_${mode.name}.png'),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
