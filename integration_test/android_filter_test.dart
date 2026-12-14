import 'dart:io';
import 'package:drift/native.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/intl.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_albums_provider.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/gallery/presentation/filter_screen.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

const _fixtureAlbum = 'GalleryCleaner_ENG05_Fixtures';
const _expectedCount = int.fromEnvironment('EXPECT_COUNT', defaultValue: 5);

Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 20),
);
GalleryLocalizations copy(WidgetTester tester) =>
    GalleryLocalizations.of(tester.element(find.byType(FilterScreen)));

Future<List<MediaRef>> openFixtureFilter(
  WidgetTester tester, {
  String locale = 'en',
  bool dark = false,
}) async {
  final container = ProviderContainer(
    overrides: [
      databaseExecutorFactoryProvider.overrideWithValue(NativeDatabase.memory),
      snapshotExecutorFactoryProvider.overrideWithValue(NativeDatabase.memory),
    ],
  );
  final keepRepository = container.listen(galleryRepositoryProvider, (_, _) {});
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    keepRepository.close();
    container.dispose();
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: GalleryCleanerApp(
        locale: Locale(locale),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      ),
    ),
  );
  await settle(tester);
  expect(container.read(appRouterProvider).state.uri.path, '/welcome');
  final welcome = locale == 'tr' ? 'Devam' : 'Continue';
  await reveal(tester, find.text(welcome));
  await tester.tap(find.text(welcome));
  await settle(tester);
  expect(container.read(appRouterProvider).state.uri.path, '/home');
  final access = container.read(galleryPermissionProvider);
  expect(
    access.canRead,
    isTrue,
    reason: 'Photo access must be granted before device fixture tests',
  );
  if (const bool.fromEnvironment('EXPECT_LIMITED')) {
    expect(access.permission, PermissionState.limited);
  }
  await reveal(
    tester,
    find.text(locale == 'tr' ? 'Fotoğrafları incele' : 'Review photos'),
  );
  await tester.tap(
    find.text(locale == 'tr' ? 'Fotoğrafları incele' : 'Review photos'),
  );
  await settle(tester);
  expect(container.read(appRouterProvider).state.uri.path, '/filter');
  final albums = await container.read(galleryAlbumsProvider.future);
  final fixtures = albums
      .where((album) => album.name == _fixtureAlbum)
      .toList();
  expect(
    fixtures.length,
    1,
    reason:
        'Exactly one generated fixture album must exist; never fall back to all photos',
  );
  final response = await container
      .read(galleryRepositoryProvider)
      .pageAssets(
        filter: GalleryFilter(albumId: fixtures.single.id),
        limit: 50,
      );
  if (response is! Success<AssetPage>) {
    throw StateError('Fixture query unavailable');
  }
  final media = response.value.items;
  expect(
    media.length,
    _expectedCount,
    reason: 'Only the selected generated fixture album is eligible',
  );
  expect(media.every((item) => item.capturedAt != null), isTrue);
  await choose(tester, copy(tester).filterAllPhotos, _fixtureAlbum);
  return media;
}

Future<void> reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 30,
    );
  } else {
    await tester.ensureVisible(target.first);
  }
  await tester.pump(const Duration(milliseconds: 150));
}

Future<void> choose(WidgetTester tester, String current, String next) async {
  await reveal(tester, find.text(current).first);
  await tester.tap(find.text(current).first);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text(next).last);
  await settle(tester);
}

Future<void> apply(WidgetTester tester, int count) async {
  final l10n = copy(tester);
  await reveal(tester, find.text(l10n.filterShowPhotos));
  await tester.tap(find.text(l10n.filterShowPhotos));
  await settle(tester);
  expect(find.text(l10n.filterMatchingPhotos(count)), findsOneWidget);
  expect(tester.takeException(), isNull);
}

Future<void> chooseMonth(WidgetTester tester, int month, String locale) async {
  final field = find.byKey(const ValueKey('month'));
  final current = tester
      .widget<DropdownButtonFormField<int>>(field)
      .initialValue!;
  if (current == month) return;
  await reveal(tester, field);
  await tester.tap(field);
  await tester.pump(const Duration(milliseconds: 300));
  final label = DateFormat.MMMM(locale).format(DateTime(2000, month));
  await tester.scrollUntilVisible(
    find.text(label),
    month < current ? -150 : 150,
    scrollable: find.byType(Scrollable).last,
    maxScrolls: 20,
  );
  await tester.tap(find.text(label).last);
  await settle(tester);
}

Future<void> range(WidgetTester tester, DateTime start, DateTime end) async {
  final button = find.text(copy(tester).filterChooseRange);
  await reveal(tester, button);
  await tester.tap(button);
  await settle(tester);
  final material = MaterialLocalizations.of(
    tester.element(find.byType(DateRangePickerDialog)),
  );
  await tester.tap(find.byTooltip(material.inputDateModeButtonLabel));
  await settle(tester);
  await tester.enterText(
    find.byType(TextField).at(0),
    material.formatCompactDate(start),
  );
  await tester.enterText(
    find.byType(TextField).at(1),
    material.formatCompactDate(end),
  );
  await tester.tap(find.text(material.okButtonLabel));
  await settle(tester);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;

  testWidgets(
    'fixture previews through production routes and native repository',
    (tester) async {
      await openFixtureFilter(tester);
      await apply(tester, _expectedCount);
      await reveal(
        tester,
        find.bySemanticsLabel(copy(tester).filterPhotoLabel(_expectedCount)),
      );
      expect(find.byType(Image), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.text('Gallery cleanup'), findsOneWidget);
    },
    skip: !Platform.isAndroid,
  );

  testWidgets(
    'native month query includes fixtures and excludes another month',
    (tester) async {
      final media = await openFixtureFilter(tester);
      final date = media.first.capturedAt!.toLocal();
      expect(
        media.every(
          (item) =>
              item.capturedAt!.toLocal().year == date.year &&
              item.capturedAt!.toLocal().month == date.month,
        ),
        isTrue,
      );
      expect(
        date.year,
        DateTime.now().year,
        reason: 'Fixture year must match the initial year control',
      );
      await choose(
        tester,
        copy(tester).filterAllDates,
        copy(tester).filterMonth,
      );
      await chooseMonth(tester, date.month, 'en');
      await apply(tester, _expectedCount);
      await chooseMonth(tester, date.month == 1 ? 2 : 1, 'en');
      expect(
        find.text(copy(tester).filterMatchingPhotos(_expectedCount)),
        findsNothing,
      );
      await apply(tester, 0);
      await chooseMonth(tester, date.month, 'en');
      await apply(tester, _expectedCount);
    },
    skip: !Platform.isAndroid,
  );

  testWidgets(
    'native local-day range, future empty result, clear and cancel',
    (tester) async {
      final media = await openFixtureFilter(tester);
      final dates = media.map((item) => item.capturedAt!.toLocal()).toList()
        ..sort();
      await choose(
        tester,
        copy(tester).filterAllDates,
        copy(tester).filterDateRange,
      );
      await range(tester, dates.first, dates.last);
      await apply(tester, _expectedCount);
      await choose(
        tester,
        copy(tester).filterDateRange,
        copy(tester).filterAllDates,
      );
      await choose(
        tester,
        copy(tester).filterAllDates,
        copy(tester).filterDateRange,
      );
      // A new page is used so the future picker starts with an empty draft.
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      await tester.tap(find.text('Review photos'));
      await settle(tester);
      await choose(tester, copy(tester).filterAllPhotos, _fixtureAlbum);
      await choose(
        tester,
        copy(tester).filterAllDates,
        copy(tester).filterDateRange,
      );
      await range(tester, DateTime(2099, 1, 1), DateTime(2099, 1, 2));
      await apply(tester, 0);
      await choose(
        tester,
        copy(tester).filterDateRange,
        copy(tester).filterAllDates,
      );
      await apply(tester, _expectedCount);
      await choose(
        tester,
        copy(tester).filterAllDates,
        copy(tester).filterDateRange,
      );
      final oldRangeLabel = find.textContaining('2099').first;
      await reveal(tester, oldRangeLabel);
      await tester.tap(oldRangeLabel);
      await settle(tester);
      await tester.tap(find.byTooltip('Close'));
      await settle(tester);
      expect(find.textContaining('2099'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
    skip: !Platform.isAndroid,
  );

  for (final locale in ['tr', 'en']) {
    for (final dark in [false, true]) {
      testWidgets(
        'native filter layout locale=$locale dark=$dark',
        (tester) async {
          await openFixtureFilter(tester, locale: locale, dark: dark);
          final context = tester.element(find.byType(FilterScreen));
          expect(Localizations.localeOf(context).languageCode, locale);
          expect(
            Theme.of(context).brightness,
            dark ? Brightness.dark : Brightness.light,
          );
          if (const bool.fromEnvironment('EXPECT_LARGE_TEXT')) {
            expect(
              MediaQuery.textScalerOf(context).scale(16),
              greaterThanOrEqualTo(24),
            );
          }
          if (const bool.fromEnvironment('EXPECT_LANDSCAPE')) {
            expect(
              MediaQuery.sizeOf(context).width >
                  MediaQuery.sizeOf(context).height,
              isTrue,
            );
          }
          await apply(tester, _expectedCount);
          await reveal(
            tester,
            find.bySemanticsLabel(
              copy(tester).filterPhotoLabel(_expectedCount),
            ),
          );
          expect(find.byType(Image), findsWidgets);
          expect(tester.takeException(), isNull);
        },
        skip: !Platform.isAndroid,
      );
    }
  }
}
