import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/review_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/review_photo_tile.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_execution_providers.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_read_scope.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import 'package:gallery_cleaner/shared/widgets/gallery_components.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'review_repository_test.dart'
    show seedReview, firstReview, reviewFixtureId;
import 'support/decision_fixture.dart';
import 'support/swipe_fixture.dart';

class ReviewHarness {
  final f = DecisionFixture();
  final permissions = FakeGalleryPermissionGateway()
    ..access = accessFor(PermissionState.limited);
  late ProviderContainer container;
  final snapshots = <ReviewSelection>[];
  final backs = <CleaningSession>[];
  int clears = 0;
  int exits = 0;
  late GalleryLocalizations l;
  Future<void> open(
    WidgetTester tester,
    Uint8List image, {
    String language = 'en',
    bool fake = true,
    bool trashEnabled = false,
    int count = 3,
    bool dark = false,
    bool reduceMotion = true,
    double textScale = 1,
  }) async {
    await tester.runAsync(() => seedReview(f, count: count));
    f.gallery.preview = image;
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(f.db),
        sessionRepositoryProvider.overrideWithValue(f.sessions),
        galleryRepositoryProvider.overrideWithValue(f.gallery),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        trashExecutionEnabledProvider.overrideWithValue(trashEnabled),
      ],
    );
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark ? GalleryTheme.dark : GalleryTheme.light,
          locale: Locale(language),
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: reduceMotion,
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          ),
          home: ReviewScreen(
            sessionId: reviewFixtureId,
            onBack: backs.add,
            onCleared: () => clears++,
            onExit: () => exits++,
            onSnapshot: fake ? snapshots.add : null,
          ),
        ),
      ),
    );
    await idle(tester);
    l = GalleryLocalizations.of(tester.element(find.byType(ReviewScreen)));
  }

  Future<void> idle(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pumpAndSettle();
      final state = container.read(swipeControllerProvider);

      if (i >= 7 && !state.busy) return;
    }
    fail('Review fixture did not settle');
  }

  Future<void> tap(
    WidgetTester tester,
    String label, {
    bool last = false,
  }) async {
    final matches = find.text(label);
    for (var i = 0; i < 30 && matches.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -180));
      await tester.pumpAndSettle();
    }
    expect(matches, findsWidgets, reason: 'Requested action must be visible');
    final target = last ? matches.last : matches.first;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await idle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.runAsync(f.close);
  }
}

void main() {
  late Uint8List image;
  setUpAll(() async => image = await swipeFixture(Colors.teal));
  for (final language in ['tr', 'en']) {
    testWidgets(
      '$language review removes candidate in SQLite and fake receives only remaining identities',
      (tester) async {
        final h = ReviewHarness();
        try {
          await h.open(tester, image, language: language);
          final page = await tester.runAsync(() => firstReview(h.f));
          final removed = page!.items.first.media.id;
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('review-preview-0')),
            180,
            scrollable: find.byType(Scrollable).first,
          );
          await h.tap(tester, h.l.reviewRemove);
          expect((await tester.runAsync(() => firstReview(h.f)))!.count, 2);
          expect(await tester.runAsync(() => h.f.count('decision_event')), 4);
          await h.tap(tester, h.l.reviewPrepare);
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text(h.l.reviewConfirmTitle),
            ),
            findsOneWidget,
          );
          expect(h.l.reviewConfirmTitle, isNot(h.l.reviewTitle));
          expect(find.textContaining(h.l.trashPolicy), findsNothing);
          await h.tap(tester, h.l.reviewDetailsTitle, last: true);
          expect(find.textContaining(h.l.trashPolicy), findsOneWidget);
          await h.tap(tester, h.l.reviewFinish);
          expect(h.snapshots.single.items.length, 2);
          expect(h.snapshots.single.items.any((e) => e.id == removed), isFalse);
          expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
          expect(tester.takeException(), isNull);
        } finally {
          await h.close(tester);
        }
      },
    );
  }

  testWidgets(
    'three column grid opens a read-only contain preview and drops bytes on access loss',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final h = ReviewHarness();
      try {
        await h.open(tester, image);
        final first = find.byKey(const ValueKey('review-preview-0'));
        final second = find.byKey(const ValueKey('review-preview-1'));
        final third = find.byKey(const ValueKey('review-preview-2'));
        await tester.scrollUntilVisible(
          first,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(first).dy, tester.getTopLeft(second).dy);
        expect(tester.getTopLeft(second).dy, tester.getTopLeft(third).dy);
        expect(
          tester.getTopLeft(third).dx,
          greaterThan(tester.getTopLeft(second).dx),
        );
        await tester.tap(first);
        await h.idle(tester);
        expect(find.byType(InteractiveViewer), findsOneWidget);
        final detail = find.descendant(
          of: find.byType(InteractiveViewer),
          matching: find.byType(Image),
        );
        expect(tester.widget<Image>(detail).fit, BoxFit.contain);
        expect((await tester.runAsync(() => firstReview(h.f)))!.count, 3);
        expect(await tester.runAsync(() => h.f.count('decision_event')), 3);
        expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
        h.permissions.access = accessFor(PermissionState.denied);
        await h.container.read(galleryPermissionProvider.notifier).refresh();
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsNothing);
        expect(h.snapshots, isEmpty);
        expect(h.permissions.requestCalls, 0);
        expect(tester.takeException(), isNull);
      } finally {
        await h.close(tester);
      }
    },
  );

  testWidgets(
    'compact missing-photo retry and remove targets remain separated',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final h = ReviewHarness();
      try {
        await h.open(tester, image, textScale: 1.4);
        h.f.gallery.missing = true;
        h.container.invalidate(galleryReadScopeProvider);
        await h.idle(tester);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('review-preview-0')),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        final tile = find.byType(ReviewPhotoTile).first;
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        final retry = find.descendant(
          of: tile,
          matching: find.widgetWithText(TextButton, h.l.commonRetry),
        );
        final remove = find.descendant(
          of: tile,
          matching: find.widgetWithText(TextButton, h.l.reviewRemove),
        );
        expect(
          tester.getRect(remove).top - tester.getRect(retry).bottom,
          greaterThanOrEqualTo(GalleryLayout.controlGap),
        );
        h.f.gallery.missing = false;
        await tester.tap(retry);
        await h.idle(tester);
        expect(retry, findsNothing);
        expect((await tester.runAsync(() => firstReview(h.f)))!.count, 3);
        expect(await tester.runAsync(() => h.f.count('decision_event')), 3);
        expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
        expect(tester.takeException(), isNull);
      } finally {
        await h.close(tester);
      }
    },
  );

  testWidgets(
    'confirmed clear saves Keep and returns home while dialog cancellation keeps the review open',
    (tester) async {
      final h = ReviewHarness();
      try {
        await h.open(tester, image);
        await tester.tap(find.text(h.l.reviewClear));
        await h.idle(tester);
        expect(find.byType(AlertDialog), findsOneWidget);
        await h.tap(tester, h.l.commonCancel);
        expect((await tester.runAsync(() => firstReview(h.f)))!.count, 3);
        expect(h.clears, 0);
        await tester.tap(find.text(h.l.reviewClear));
        await h.idle(tester);
        expect(find.byType(AlertDialog), findsOneWidget);
        h.container.invalidate(galleryReadScopeProvider);
        await h.idle(tester);
        await h.tap(tester, h.l.reviewClearConfirm);
        expect((await tester.runAsync(() => firstReview(h.f)))!.count, 0);
        expect(h.clears, 1);
        expect(find.text(h.l.reviewEmpty), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, h.l.reviewPrepare),
              )
              .onPressed,
          isNull,
        );
        expect(h.snapshots, isEmpty);
        expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
      } finally {
        await h.close(tester);
      }
    },
  );

  testWidgets(
    'fresh unknown favorite protects all; zero eligible snapshot cannot confirm',
    (tester) async {
      final h = ReviewHarness();
      try {
        await h.open(tester, image);
        h.f.gallery.favorite = null;
        await h.tap(tester, h.l.reviewPrepare);
        expect(
          find.textContaining(h.l.reviewSelection(0, 3, 0)),
          findsOneWidget,
        );
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, h.l.reviewFinish),
              )
              .onPressed,
          isNull,
        );
        expect(h.snapshots, isEmpty);
      } finally {
        await h.close(tester);
      }
    },
  );

  testWidgets(
    'unavailable trash offers save and exit without preparation or a dead-end dialog',
    (tester) async {
      final h = ReviewHarness();
      try {
        await h.open(tester, image, fake: false);
        final before = (await tester.runAsync(h.f.position))!.session;
        final candidates = (await tester.runAsync(
          () => firstReview(h.f),
        ))!.items.map((item) => item.media.id).toList();
        final resolves = h.f.gallery.resolves;
        expect(find.text(h.l.reviewNativeUnavailable), findsOneWidget);
        expect(find.text(h.l.reviewPrepare), findsNothing);
        expect(find.text(h.l.reviewSystemAction), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, h.l.reviewSaveExit),
              )
              .onPressed,
          isNotNull,
        );
        await h.tap(tester, h.l.reviewSaveExit);
        expect(h.exits, 1);
        expect(h.backs, isEmpty);
        expect(h.clears, 0);
        final after = (await tester.runAsync(h.f.position))!.session;
        expect(after.status, CleaningSessionStatus.review);
        expect(after.status, before.status);
        expect(after.cursor, before.cursor);
        expect(after.revision, before.revision);
        expect(
          (await tester.runAsync(
            () => firstReview(h.f),
          ))!.items.map((item) => item.media.id),
          orderedEquals(candidates),
        );
        expect(h.f.gallery.resolves, resolves);
        expect(h.snapshots, isEmpty);
        expect(await tester.runAsync(() => h.f.count('decision_event')), 3);
        expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        await h.close(tester);
      }
    },
  );

  testWidgets(
    'permission revocation disables an already prepared fake continuation and hides candidate bytes',
    (tester) async {
      final h = ReviewHarness();
      try {
        await h.open(tester, image);
        await h.tap(tester, h.l.reviewPrepare);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, h.l.reviewFinish),
              )
              .onPressed,
          isNotNull,
        );
        h.permissions.access = accessFor(PermissionState.denied);
        await h.container.read(galleryPermissionProvider.notifier).refresh();
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, h.l.reviewFinish),
              )
              .onPressed,
          isNull,
        );
        expect(find.byType(Image), findsNothing);
        expect(h.snapshots, isEmpty);
        await tester.tap(find.text(h.l.commonCancel));
        await tester.pumpAndSettle();
        expect(find.text(h.l.homeAccessLost), findsOneWidget);
      } finally {
        await h.close(tester);
      }
    },
  );

  testWidgets(
    'prepared preview stops busy animation while retaining its interaction lock',
    (tester) async {
      final h = ReviewHarness();
      try {
        await h.open(tester, image, reduceMotion: false);
        await h.tap(tester, h.l.reviewPrepare);
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, h.l.reviewPrepare),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, h.l.reviewFinish),
              )
              .onPressed,
          isNotNull,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, h.l.reviewPrepare),
              )
              .onPressed,
          isNotNull,
        );
        expect(tester.takeException(), isNull);
      } finally {
        await h.close(tester);
      }
    },
  );
  for (final dark in [false, true]) {
    testWidgets(
      '320px/200% ${dark ? 'dark' : 'light'} review has semantics and no overflow',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final semantics = tester.ensureSemantics();

        final h = ReviewHarness();
        try {
          await h.open(tester, image, language: 'tr', dark: dark, textScale: 2);
          expect(
            tester
                .getSemantics(
                  find.widgetWithText(FilledButton, h.l.reviewPrepare),
                )
                .label,
            contains(h.l.reviewPrepare),
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          expect(FocusManager.instance.primaryFocus, isNotNull);
          expect(tester.takeException(), isNull);
          await h.tap(tester, h.l.reviewPrepare);
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
          await h.close(tester);
        }
      },
    );
  }

  for (final language in ['tr', 'en']) {
    testWidgets(
      '$language compact multi-page review separates footer and confirmation actions',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final h = ReviewHarness();
        try {
          await h.open(
            tester,
            image,
            language: language,
            count: 101,
            textScale: 1.4,
          );
          final prepare = tester.getRect(
            find.widgetWithText(FilledButton, h.l.reviewPrepare),
          );
          final edit = tester.getRect(
            find.widgetWithText(TextButton, h.l.reviewClear),
          );
          expect(
            edit.top - prepare.bottom,
            greaterThanOrEqualTo(GalleryLayout.controlGap),
          );

          final next = find.text(h.l.reviewNext);
          await tester.scrollUntilVisible(
            next,
            2000,
            maxScrolls: 40,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(next);
          await h.idle(tester);
          await tester.scrollUntilVisible(
            find.text(h.l.reviewPhoto(51)),
            180,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(h.l.reviewPhoto(51)), findsOneWidget);
          expect(find.text(h.l.reviewPhoto(1)), findsNothing);
          final previous = find.text(h.l.reviewPrevious);
          await tester.scrollUntilVisible(
            previous,
            2000,
            maxScrolls: 40,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(
            find.widgetWithText(GalleryAction, h.l.commonBack),
          );
          await tester.pumpAndSettle();
          final footer = [
            for (final label in [
              h.l.reviewPrevious,
              h.l.reviewNext,
              h.l.commonBack,
            ])
              tester.getRect(find.widgetWithText(GalleryAction, label)),
          ];
          for (var i = 1; i < footer.length; i++) {
            expect(
              footer[i].top - footer[i - 1].bottom,
              greaterThanOrEqualTo(GalleryLayout.controlGap),
            );
          }
          await tester.tap(previous);
          await h.idle(tester);
          await tester.scrollUntilVisible(
            find.text(h.l.reviewPhoto(1)),
            180,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(h.l.reviewPhoto(1)), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          await h.close(tester);
        }
      },
    );
  }

  testWidgets(
    'finished review keeps review status and has no fabricated active cursor',
    (tester) async {
      final h = ReviewHarness();
      try {
        await h.open(tester, image);
        final finished = await tester.runAsync(
          () => h.container
              .read(swipeControllerProvider.notifier)
              .leaveReview(reviewFixtureId),
        );
        expect(finished!.status, CleaningSessionStatus.review);
        expect(finished.cursor, isNull);
      } finally {
        await h.close(tester);
      }
    },
  );
}
