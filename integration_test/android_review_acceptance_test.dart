import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/recent_session.dart';
import 'package:gallery_cleaner/features/cleaning/application/review_controller.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/review_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/swipe_screen.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/gallery/data/device_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/gallery/presentation/filter_screen.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'package:gallery_cleaner/infrastructure/database/snapshot_staging_database.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import '../test/features/cleaning/support/decision_fixture.dart';
import '../test/features/cleaning/support/decision_screen_scenario.dart';
import '../test/features/cleaning/support/swipe_fixture.dart';
import 'android_filter_test.dart' as ui;
import 'support/fixture_gallery_fence.dart';

class DeviceReviewHarness {
  late Directory parent, directory;
  late AppDatabase db;
  late SnapshotStagingDatabase staging;
  late ProviderContainer container;
  late GalleryLocalizations l;
  late String id;
  bool initialized = false;
  late FixtureGalleryFence gallery;
  String get path => container.read(appRouterProvider).state.uri.path;
  Future<void> open(WidgetTester tester, String language) async {
    parent = await getTemporaryDirectory();
    directory = await parent.createTemp('eng16-18-device-');
    db = AppDatabase(NativeDatabase(File('${directory.path}/review.sqlite')));
    staging = SnapshotStagingDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        snapshotStagingDatabaseProvider.overrideWithValue(staging),
        galleryRepositoryProvider.overrideWith((ref) {
          final access = ref.watch(galleryPermissionProvider);
          gallery = FixtureGalleryFence(
            DeviceGalleryRepository(
              permissions: ref.watch(galleryPermissionGatewayProvider),
              isCurrent: () =>
                  ref.mounted &&
                  access.canRead &&
                  ref.read(galleryPermissionProvider).canRead &&
                  ref.read(galleryPermissionProvider).revision ==
                      access.revision,
            ),
          );
          return gallery;
        }),
      ],
    );
    initialized = true;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: GalleryCleanerApp(
          locale: Locale(language),
          themeMode: language == 'tr' ? ThemeMode.dark : ThemeMode.light,
        ),
      ),
    );
    await ui.settle(tester);
    await tap(tester, language == 'tr' ? 'Devam' : 'Continue');
    expect(path, '/home');
    expect(
      container.read(galleryPermissionProvider).permission,
      PermissionState.limited,
    );
    await tap(
      tester,
      language == 'tr' ? 'Fotoğrafları incele' : 'Review photos',
    );
    l = GalleryLocalizations.of(tester.element(find.byType(FilterScreen)));
    final albums = await gallery.listAlbums();
    expect(albums, isA<Success>());
    final fixture = (albums as Success).value.single;
    final page = await gallery.pageAssets(
      filter: GalleryFilter(albumId: fixture.id),
      limit: 50,
    );
    expect(page, isA<Success<AssetPage>>());
    final photos = (page as Success<AssetPage>).value.items;
    expect(photos.length, 5);
    expect(
      photos.every((e) => e.isFavorite == false),
      isTrue,
      reason:
          'Only non-favorite generated fixtures are used for consecutive swipe acceptance',
    );
    final hashes = <int>{};
    for (final photo in photos) {
      final thumbnail = await gallery.thumbnail(photo.id, size: 192);
      expect(thumbnail, isA<Success>());
      final bytes = (thumbnail as Success).value;
      expect(bytes != null, isTrue);
      hashes.add(Object.hashAll(bytes));
    }
    expect(
      hashes.length,
      5,
      reason: 'Five distinct synthetic previews required',
    );
    await ui.choose(tester, l.filterAllPhotos, 'GalleryCleaner_ENG05_Fixtures');
    await ui.apply(tester, 5);
    await tap(tester, l.commonContinue);
    id = container.read(recentSessionProvider)!.id;
    expect(find.byType(SwipeScreen), findsOneWidget);
    if (const bool.fromEnvironment('EXPECT_LARGE_TEXT')) {
      expect(
        MediaQuery.textScalerOf(
          tester.element(find.byType(SwipeScreen)),
        ).scale(10),
        greaterThanOrEqualTo(19.9),
      );
    }
    if (const bool.fromEnvironment('EXPECT_LANDSCAPE')) {
      final size = MediaQuery.sizeOf(tester.element(find.byType(SwipeScreen)));
      expect(size.width, greaterThan(size.height));
    }
    await photoReady(tester);
  }

  Future<void> tap(
    WidgetTester tester,
    String label, {
    bool last = false,
  }) async {
    final matches = find.text(label);
    // Repeated row labels can be absent before lazy construction and can match
    // several rows afterwards. Scroll with the raw finder, then pick one.
    for (
      var attempt = 0;
      attempt < 30 && matches.evaluate().isEmpty;
      attempt++
    ) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(
      matches.evaluate().isNotEmpty,
      isTrue,
      reason: 'Requested control must become visible',
    );
    final target = last ? matches.last : matches.first;
    await ui.reveal(tester, target);
    await tester.tap(target);
    await ui.settle(tester);
  }

  Future<SessionPosition> position() async =>
      (await container.read(sessionControllerProvider).position(id)
              as Success<SessionPosition?>)
          .value!;
  Future<ReviewPage> review() async =>
      (await container.read(reviewRepositoryProvider).page((
                sessionId: id,
                after: null,
                revision: null,
              ))
              as Success<ReviewPage>)
          .value;
  Future<int> count(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM $table').getSingle())
          .read<int>('n');
  Future<void> photoReady(WidgetTester tester) async {
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await ui.settle(tester);
      final button = find.widgetWithText(FilledButton, l.swpAction1);
      if (button.evaluate().isNotEmpty &&
          tester.widget<FilledButton>(button).onPressed != null) {
        return;
      }
    }
    fail('Decoded fixture photo did not become actionable');
  }

  Future<void> left(WidgetTester tester) async {
    await photoReady(tester);
    final target = find.byKey(const ValueKey('swipe-gesture'));
    await ui.reveal(tester, target);
    await tester.timedDrag(
      target,
      Offset(-tester.getSize(target).width * .6, 0),
      const Duration(milliseconds: 700),
    );
    await ui.settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    if (!initialized) return;
    await tester.pumpWidget(const SizedBox());
    await ui.settle(tester);
    container.dispose();
    await staging.close();
    await db.close();
    if (!directory.absolute.path.startsWith(
      '${parent.absolute.path}${Platform.pathSeparator}',
    )) {
      throw StateError('Unsafe fixture cleanup refused');
    }
    await directory.delete(recursive: true);
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;
  testWidgets(
    'Android file SQLite rollback, exact retry and multi-undo survive reopen',
    (tester) async {
      final parent = await getTemporaryDirectory();
      final directory = await parent.createTemp('eng16-17-atomic-');
      final file = File('${directory.path}/decisions.sqlite');
      var fixture = DecisionFixture(executor: NativeDatabase(file));
      try {
        final image = await swipeFixture(Colors.purple);
        await runDecisionScreenScenario(
          tester,
          fixture,
          image,
          verifyUndo: true,
        );
        await fixture.close();
        fixture = DecisionFixture(executor: NativeDatabase(file));
        expect((await fixture.position()).session.cursor, 1);
        expect((await fixture.position()).session.revision, 5);
        expect(await fixture.count('decision_event'), 5);
        binding.reportData = {
          'atomicSqlite': true,
          'rollbackAndExactRetry': true,
          'multiUndoAndReopen': true,
          'privateProductDatabaseUsed': false,
          'nativeTrashCalls': 0,
        };
      } finally {
        await fixture.close();
        if (!directory.absolute.path.startsWith(
          '${parent.absolute.path}${Platform.pathSeparator}',
        )) {
          throw StateError('Unsafe fixture cleanup refused');
        }
        await directory.delete(recursive: true);
      }
    },
    skip: !Platform.isAndroid,
  );

  for (final language in ['en', 'tr']) {
    testWidgets(
      'Real limited fixture gallery: decisions, Undo, Review and back ($language)',
      (tester) async {
        final h = DeviceReviewHarness();
        try {
          await h.open(tester, language);
          for (var i = 0; i < 3; i++) {
            await h.left(tester);
            expect((await h.position()).ordinal, i + 1);
            expect(await h.count('decision_event'), i + 1);
          }
          await h.photoReady(tester);
          await ui.reveal(tester, find.text(h.l.swpAction1));
          await tester.tap(find.text(h.l.swpAction1));
          await tester.tap(find.text(h.l.swpAction1));
          await ui.settle(tester);
          expect(
            await h.count('decision_event'),
            4,
            reason: 'Double tap cannot produce duplicate decisions',
          );
          expect((await h.position()).ordinal, 4);
          await h.left(tester);
          expect(
            (await h.position()).session.status,
            CleaningSessionStatus.review,
          );
          expect((await h.position()).session.cursor, isNull);
          await h.tap(tester, h.l.reviewTitle);
          expect(find.byType(ReviewScreen), findsOneWidget);
          expect((await h.review()).count, 4);
          expect((await h.review()).unknownSizes, 4);
          expect((await h.review()).knownBytes, 0);
          for (final ordinal in [4, 3, 2]) {
            await h.tap(tester, h.l.swpAction3);
            expect(find.byType(SwipeScreen), findsOneWidget);
            expect((await h.position()).ordinal, ordinal);
            await h.photoReady(tester);
          }
          await h.tap(tester, h.l.reviewTitle);
          final before = await h.review();
          expect(before.count, 2);
          final removed = before.items.first.media.id;
          await h.tap(tester, h.l.reviewRemove);
          final after = await h.review();
          expect(after.count, 1);
          final selection = await h.container
              .read(reviewControllerProvider)
              .prepare(h.id, after.revision);
          expect(selection is Success<ReviewSelection>, isTrue);
          expect(
            (selection as Success<ReviewSelection>).value.items.any(
              (e) => e.id == removed,
            ),
            isFalse,
          );
          await h.tap(tester, h.l.reviewPrepare);
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(
            tester
                .widget<FilledButton>(
                  find.widgetWithText(FilledButton, h.l.reviewFinish),
                )
                .onPressed,
            isNull,
          );
          await h.tap(tester, h.l.commonCancel);
          await h.tap(tester, h.l.swpAction3);
          expect((await h.position()).ordinal, 1);
          final removedRow = await h.db
              .customSelect(
                "SELECT COUNT(*) AS n FROM session_item WHERE ordinal=0 AND decision='keep'",
              )
              .getSingle();
          expect(
            removedRow.read<int>('n'),
            1,
            reason: 'Undo cannot restore explicitly removed candidate',
          );
          await h.left(tester);
          await h.tap(tester, h.l.reviewTitle);
          expect((await h.review()).count, 1);
          await h.tap(tester, h.l.reviewClear);
          await h.tap(tester, h.l.commonCancel);
          expect((await h.review()).count, 1);
          await h.tap(tester, h.l.reviewClear);
          await h.tap(tester, h.l.reviewClear, last: true);
          expect((await h.review()).count, 0);
          expect(
            tester
                .widget<FilledButton>(
                  find.widgetWithText(FilledButton, h.l.reviewPrepare),
                )
                .onPressed,
            isNull,
          );
          await tester.binding.handlePopRoute();
          await ui.settle(tester);
          expect(find.byType(SwipeScreen), findsOneWidget);
          expect((await h.position()).ordinal, 2);
          for (var i = 0; i < 3; i++) {
            await h.photoReady(tester);
            await h.tap(tester, h.l.swpAction1);
          }
          expect((await h.position()).session.cursor, isNull);
          await h.tap(tester, h.l.reviewTitle);
          await tester.binding.handlePopRoute();
          await ui.settle(tester);
          expect(h.path, '/home');
          expect(
            (await h.position()).session.status,
            CleaningSessionStatus.review,
          );
          expect(await h.count('trash_operation'), 0);
          expect(
            await h.db.customSelect('PRAGMA foreign_key_check').get(),
            isEmpty,
          );
          expect(tester.takeException(), isNull);
          binding.reportData = {
            ...?binding.reportData,
            language: {
              'realNativeGallery': true,
              'limitedPhotos': 5,
              'distinctThumbnails': 5,
              'largeTextAsserted': const bool.fromEnvironment(
                'EXPECT_LARGE_TEXT',
              ),
              'landscapeAsserted': const bool.fromEnvironment(
                'EXPECT_LANDSCAPE',
              ),
              'successiveCandidates': 3,
              'doubleTapSingleDecision': true,
              'multiUndo': true,
              'reviewRemovalExcluded': true,
              'clearCancelAndConfirm': true,
              'partialAndFinishedBack': true,
              'nativeTrashCalls': 0,
              'privateProductDatabaseUsed': false,
            },
          };
        } finally {
          await h.close(tester);
        }
      },
      skip: !Platform.isAndroid,
    );
  }
}
