import 'dart:io';
import 'package:drift/native.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/shared/widgets/design_system_preview.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const expectedRead = bool.fromEnvironment('EXPECT_READ', defaultValue: true);

  testWidgets(
    'real Android permission guards startup without auto prompt',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          databaseExecutorFactoryProvider.overrideWithValue(
            NativeDatabase.memory,
          ),
          snapshotExecutorFactoryProvider.overrideWithValue(
            NativeDatabase.memory,
          ),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        container.dispose();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const GalleryCleanerApp(locale: Locale('en')),
        ),
      );
      await tester.pumpAndSettle();
      expect(container.read(appRouterProvider).state.uri.path, '/welcome');
      expect(
        find.text(
          'This app never permanently deletes your photos. Confirmed selections are moved to the system trash.',
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(find.text('Continue'), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(container.read(galleryPermissionProvider).canRead, expectedRead);
      expect(
        container.read(appRouterProvider).state.uri.path,
        expectedRead ? '/home' : '/permission',
      );
      if (!expectedRead) {
        expect(find.text('Request photo access'), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        expect(container.read(appRouterProvider).state.uri.path, '/permission');
      }
      expect(tester.takeException(), isNull);
    },
    skip: !Platform.isAndroid,
  );

  for (final english in [false, true]) {
    for (final dark in [false, true]) {
      for (final large in [false, true]) {
        testWidgets(
          'tablet preview english=$english dark=$dark large=$large',
          (tester) async {
            await tester.pumpWidget(DesignSystemPreviewApp(key: UniqueKey()));
            await tester.pump(const Duration(milliseconds: 500));
            final originalScale = MediaQuery.textScalerOf(
              tester.element(find.byType(ListView)),
            ).scale(10);
            if (english) {
              await tester.tap(find.byType(DropdownButtonFormField<Locale>));
              await tester.pump(const Duration(milliseconds: 500));
              await tester.tap(find.text('English').last);
              await tester.pump(const Duration(milliseconds: 500));
            }
            await tester.tap(find.byType(DropdownButtonFormField<ThemeMode>));
            await tester.pump(const Duration(milliseconds: 500));
            final label = english
                ? (dark ? 'Dark' : 'Light')
                : (dark ? 'Koyu' : 'Açık');
            await tester.tap(find.text(label).last);
            await tester.pump(const Duration(milliseconds: 500));
            if (large) {
              await tester.tap(find.byType(SwitchListTile));
              await tester.pump(const Duration(milliseconds: 500));
            }
            final context = tester.element(find.byType(ListView));
            expect(
              Localizations.localeOf(context).languageCode,
              english ? 'en' : 'tr',
            );
            expect(
              Theme.of(context).brightness,
              dark ? Brightness.dark : Brightness.light,
            );
            expect(
              MediaQuery.textScalerOf(context).scale(10),
              large ? 20 : originalScale,
            );
            expect(tester.takeException(), isNull);
            for (var page = 0; page < 9; page++) {
              await tester.drag(find.byType(ListView), const Offset(0, -400));
              await tester.pump(const Duration(milliseconds: 300));
              expect(tester.takeException(), isNull);
            }
          },
          skip: !Platform.isAndroid,
        );
      }
    }
  }
}
