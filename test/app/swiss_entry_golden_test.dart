import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/presentation/onboarding_screen.dart';
import 'package:gallery_cleaner/app/presentation/permission_screen.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import 'package:gallery_cleaner/shared/widgets/gallery_brand.dart';
import 'package:gallery_cleaner/shared/widgets/gallery_components.dart';

import '../features/gallery/support/fake_gallery_permission_gateway.dart';

const _capture = ValueKey('entry-capture');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await (FontLoader('Inter')
          ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('bundled splash $mode', (tester) async {
      await _open(tester, const GallerySplashView(), dark: dark);
      expect(find.byType(GalleryBrandMark), findsOneWidget);
      await _golden(tester, 'splash_$mode');
    });

    testWidgets('onboarding composition $mode', (tester) async {
      await _open(
        tester,
        GalleryOnboardingScreen(onComplete: () {}),
        dark: dark,
      );
      await _golden(tester, 'onboarding_1_$mode');
    });

    testWidgets('denied permission $mode never prompts on display', (
      tester,
    ) async {
      final h = await _permission(tester, PermissionState.denied, dark: dark);
      expect(h.gateway.requestCalls, 0);
      expect(h.gateway.settingsCalls, 0);
      expect(h.gateway.manageCalls, 0);
      await _golden(tester, 'permission_denied_$mode');
    });

    for (final error in [false, true]) {
      final state = error ? 'error' : 'empty';
      testWidgets('shared recoverable $state $mode', (tester) async {
        var retries = 0;
        await _open(
          tester,
          Scaffold(
            body: Builder(
              builder: (context) {
                final l10n = GalleryLocalizations.of(context);
                return GalleryStateView(
                  title: error ? l10n.galleryError : l10n.galleryEmpty,
                  icon: error
                      ? Icons.error_outline
                      : Icons.photo_library_outlined,
                  actionLabel: l10n.commonRetry,
                  onAction: () => retries++,
                );
              },
            ),
          ),
          dark: dark,
        );
        await _golden(tester, '${state}_$mode');
        await tester.tap(find.byType(FilledButton));
        expect(retries, 1);
      });
    }
  }

  testWidgets('onboarding advances through three pages before completion', (
    tester,
  ) async {
    var completions = 0;
    await _open(
      tester,
      GalleryOnboardingScreen(onComplete: () => completions++),
    );
    final l10n = GalleryLocalizations.of(
      tester.element(find.byType(GalleryOnboardingScreen)),
    );
    expect(find.text(l10n.welcomeTitle), findsOneWidget);
    for (final (page, title) in [
      (2, l10n.welcomeSwipeTitle),
      (3, l10n.welcomeSafeTitle),
    ]) {
      await tester.tap(find.text(l10n.commonContinue));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(completions, 0);
      await _golden(tester, 'onboarding_${page}_light');
    }
    await tester.ensureVisible(find.text(l10n.trashPolicy));
    expect(find.text(l10n.trashRetention), findsOneWidget);
    await tester.tap(find.text(l10n.welcomeStart));
    await tester.pumpAndSettle();
    expect(completions, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Skip is an explicit completion action on the first page', (
    tester,
  ) async {
    var completions = 0;
    await _open(
      tester,
      GalleryOnboardingScreen(onComplete: () => completions++),
      locale: 'en',
    );
    expect(completions, 0);
    await tester.tap(find.text('Skip'));
    expect(completions, 1);
  });

  testWidgets('Not now returns control without requesting photo access', (
    tester,
  ) async {
    final h = await _permission(tester, PermissionState.denied);
    final l10n = GalleryLocalizations.of(
      tester.element(find.byType(GalleryPermissionScreen)),
    );
    await tester.ensureVisible(find.text(l10n.permissionNotNow));
    await tester.tap(find.text(l10n.permissionNotNow));
    await tester.pumpAndSettle();
    expect(h.notNowCalls, 1);
    expect(h.continueCalls, 0);
    expect(h.gateway.requestCalls, 0);
    expect(h.gateway.settingsCalls, 0);
  });

  for (final (locale, width, scale) in [
    ('tr', 390.0, 1.0),
    ('en', 320.0, 2.0),
  ]) {
    testWidgets('$locale permission buttons keep separate touch areas', (
      tester,
    ) async {
      final h = await _permission(
        tester,
        PermissionState.denied,
        locale: locale,
        size: Size(width, 844),
        textScale: scale,
      );
      final l10n = GalleryLocalizations.of(
        tester.element(find.byType(GalleryPermissionScreen)),
      );
      await tester.ensureVisible(find.text(l10n.permissionRefresh));
      await tester.pumpAndSettle();
      final request = tester.getRect(
        find.widgetWithText(FilledButton, l10n.permissionAction),
      );
      Rect secondary(String label) =>
          tester.getRect(find.widgetWithText(TextButton, label));
      final notNow = secondary(l10n.permissionNotNow);
      final settings = secondary(l10n.permissionSettings);
      final refresh = secondary(l10n.permissionRefresh);
      expect(notNow.top - request.bottom, greaterThanOrEqualTo(8));
      expect(settings.top - notNow.bottom, greaterThanOrEqualTo(8));
      final auxiliaryGap = (settings.top - refresh.top).abs() < .5
          ? refresh.left - settings.right
          : refresh.top - settings.bottom;
      expect(auxiliaryGap, greaterThanOrEqualTo(8));
      for (final rect in [request, notNow, settings, refresh]) {
        expect(rect.height, greaterThanOrEqualTo(48));
      }
      expect(h.gateway.requestCalls, 0);
      expect(h.gateway.settingsCalls, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('only the access button requests permission', (tester) async {
    final h = await _permission(tester, PermissionState.denied);
    final l10n = GalleryLocalizations.of(
      tester.element(find.byType(GalleryPermissionScreen)),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(h.gateway.requestCalls, 0);
    await tester.ensureVisible(find.text(l10n.permissionAction));
    await tester.tap(find.text(l10n.permissionAction));
    await tester.pumpAndSettle();
    expect(h.gateway.requestCalls, 1);
    expect(h.container.read(galleryPermissionProvider).canRead, isFalse);
  });

  testWidgets(
    'limited permission offers reselection and keeps limited access',
    (tester) async {
      final h = await _permission(tester, PermissionState.limited);
      final l10n = GalleryLocalizations.of(
        tester.element(find.byType(GalleryPermissionScreen)),
      );
      expect(find.text(l10n.permissionLimited), findsOneWidget);
      expect(find.text(l10n.permissionAction), findsNothing);
      await _golden(tester, 'permission_limited_light');
      await tester.ensureVisible(find.text(l10n.permissionSelection));
      await tester.tap(find.text(l10n.permissionSelection));
      await tester.pumpAndSettle();
      expect(h.gateway.manageCalls, 1);
      expect(h.gateway.requestCalls, 0);
      expect(
        h.container.read(galleryPermissionProvider).permission,
        PermissionState.limited,
      );
      await tester.tap(find.text(l10n.commonContinue));
      expect(h.continueCalls, 1);
    },
  );

  for (final locale in ['tr', 'en']) {
    testWidgets('$locale entry screens remain usable at 320px and 200% text', (
      tester,
    ) async {
      var completed = 0;
      await _open(
        tester,
        GalleryOnboardingScreen(onComplete: () => completed++),
        locale: locale,
        size: const Size(320, 568),
        textScale: 2,
      );
      final l10n = GalleryLocalizations.of(
        tester.element(find.byType(GalleryOnboardingScreen)),
      );
      for (var page = 0; page < 2; page++) {
        await tester.tap(find.text(l10n.commonContinue));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.text(l10n.welcomeStart));
      expect(completed, 1);
      final h = await _permission(
        tester,
        PermissionState.denied,
        locale: locale,
        size: const Size(320, 568),
        textScale: 2,
      );
      await tester.ensureVisible(find.text(l10n.permissionNotNow));
      await tester.tap(find.text(l10n.permissionNotNow));
      expect(h.notNowCalls, 1);
      expect(h.gateway.requestCalls, 0);
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _open(
  WidgetTester tester,
  Widget child, {
  bool dark = false,
  String locale = 'tr',
  Size size = const Size(390, 844),
  double textScale = 1,
  ProviderContainer? container,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final app = MaterialApp(
    locale: Locale(locale),
    supportedLocales: GalleryLocalizations.supportedLocales,
    localizationsDelegates: GalleryLocalizations.localizationsDelegates,
    theme: dark ? GalleryTheme.dark : GalleryTheme.light,
    home: child,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: true,
        textScaler: TextScaler.linear(textScale),
      ),
      child: RepaintBoundary(key: _capture, child: child!),
    ),
  );
  await tester.pumpWidget(
    container == null
        ? app
        : UncontrolledProviderScope(container: container, child: app),
  );
  await tester.runAsync(() async {
    final context = tester.element(find.byKey(_capture));
    // Match Image.asset's bounded decode variants. Assets are repository-owned
    // generated scenery, never read from a user's photo library.
    for (final (asset, width) in [
      (GalleryBrandAssets.coast, 640),
      (GalleryBrandAssets.coast, 960),
      (GalleryBrandAssets.trail, 640),
    ]) {
      await precacheImage(
        ResizeImage(AssetImage(asset), width: width),
        context,
      );
    }
  });
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<_PermissionHarness> _permission(
  WidgetTester tester,
  PermissionState permission, {
  bool dark = false,
  String locale = 'tr',
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final h = _PermissionHarness(permission);
  addTearDown(h.container.dispose);
  await h.container.read(galleryPermissionProvider.notifier).refresh();
  await _open(
    tester,
    GalleryPermissionScreen(
      onContinue: () => h.continueCalls++,
      onNotNow: () => h.notNowCalls++,
    ),
    dark: dark,
    locale: locale,
    size: size,
    textScale: textScale,
    container: h.container,
  );
  return h;
}

Future<void> _golden(WidgetTester tester, String name) async {
  await expectLater(
    find.byKey(_capture),
    matchesGoldenFile('goldens/entry/$name.png'),
  );
  expect(tester.takeException(), isNull);
}

class _PermissionHarness {
  _PermissionHarness(PermissionState permission) {
    gateway.access = accessFor(permission);
    container = ProviderContainer(
      overrides: [
        galleryPermissionGatewayProvider.overrideWithValue(gateway),
        appDatabaseProvider.overrideWith(
          (ref) => throw StateError('Entry screen must not open a database'),
        ),
      ],
    );
  }

  final gateway = FakeGalleryPermissionGateway();
  late final ProviderContainer container;
  int continueCalls = 0;
  int notNowCalls = 0;
}
