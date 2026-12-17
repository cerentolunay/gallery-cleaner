import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/review_screen.dart';
import 'package:gallery_cleaner/features/cleaning/review_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_execution_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_gateway_provider.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'support/review_fixture.dart';
import 'support/swipe_fixture.dart';

class ReviewHarness {
  final f = ReviewFixture();
  final permissions = FakeGalleryPermissionGateway()
    ..access = accessFor(PermissionState.authorized);
  late ProviderContainer container;
  int backs = 0, clears = 0, exits = 0;
  late GalleryLocalizations l10n;
  Future<void> open(
    WidgetTester tester, {
    String language = 'en',
    bool dark = false,
    double scale = 1,
    bool? favorite = false,
    bool trashEnabled = true,
    TrashGateway? trash,
    TrashOperationRepository? operations,
  }) async {
    await tester.runAsync(f.startReview);
    f.gallery.favorite = favorite;
    f.gallery.preview = await tester.runAsync(() => swipeFixture(Colors.teal));
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(f.db),
        sessionRepositoryProvider.overrideWithValue(f.sessions),
        galleryRepositoryProvider.overrideWithValue(f.gallery),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        reviewGatewayProvider.overrideWithValue(f.gateway),
        trashExecutionEnabledProvider.overrideWithValue(trashEnabled),
        if (trash != null) trashGatewayProvider.overrideWithValue(trash),
        if (operations != null)
          trashOperationRepositoryProvider.overrideWithValue(operations),
      ],
    );
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: dark ? GalleryTheme.dark : GalleryTheme.light,
          locale: Locale(language),
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: ReviewScreen(
            sessionId: 'decision-fixture-session',
            onBack: (_) => backs++,
            onCleared: () => clears++,
            onExit: () => exits++,
          ),
        ),
      ),
    );
    await idle(tester);
    l10n = GalleryLocalizations.of(tester.element(find.byType(ReviewScreen)));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      container.dispose();
      await tester.runAsync(f.close);
    });
  }

  Future<void> idle(WidgetTester tester) async {
    for (var i = 0; i < 150; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pumpAndSettle();
      final page = container.read(
        reviewPageProvider((
          sessionId: 'decision-fixture-session',
          after: null,
          revision: null,
        )),
      );
      if (!container.read(swipeControllerProvider).busy && !page.isLoading) {
        return;
      }
    }
    fail('Synthetic review did not settle');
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
}

void main() {
  for (final language in ['tr', 'en']) {
    testWidgets(
      '$language real SQLite remove, immutable preview, bulk rollback/retry and empty gate',
      (tester) async {
        final h = ReviewHarness();
        await h.open(tester, language: language);
        final l = h.l10n;
        expect(find.text(l.reviewSummary(3, 300, 1)), findsOneWidget);
        expect(find.textContaining(l.reviewSizeHelp), findsNothing);
        await h.tap(tester, l.reviewDetailsTitle);
        expect(find.textContaining(l.reviewSizeHelp), findsOneWidget);
        await h.tap(tester, l.reviewDetailsTitle);
        await h.tap(tester, l.reviewRemove);
        expect(find.text(l.reviewSummary(2, 200, 1)), findsOneWidget);
        await h.tap(tester, l.reviewPrepare);
        for (
          var i = 0;
          i < 100 && find.byType(AlertDialog).evaluate().isEmpty;
          i++
        ) {
          await h.idle(tester);
        }
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(h.f.gateway.snapshots.single.media.length, 2);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, l.reviewSystemAction),
              )
              .onPressed,
          isNotNull,
        );
        await h.tap(tester, l.commonCancel);
        expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
        await tester.runAsync(
          () => h.f.db.customStatement(
            'CREATE TEMP TRIGGER fixture_abort BEFORE UPDATE ON cleaning_session '
            "BEGIN SELECT RAISE(ABORT,'synthetic failure'); END",
          ),
        );
        await h.tap(tester, l.reviewClear);
        await h.tap(tester, l.reviewClearConfirm);
        expect(
          h.container.read(swipeControllerProvider).reviewRetry,
          isNotNull,
        );
        expect(await tester.runAsync(() => h.f.count('decision_event')), 4);
        expect(h.clears, 0);
        expect(find.text(l.reviewSummary(2, 200, 1)), findsOneWidget);
        await tester.runAsync(
          () => h.f.db.customStatement('DROP TRIGGER fixture_abort'),
        );
        await h.tap(tester, l.commonRetry);
        expect(h.clears, 1);
        expect(find.text(l.reviewEmpty), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, l.reviewPrepare),
              )
              .onPressed,
          isNull,
        );
        expect(await tester.runAsync(() => h.f.count('decision_event')), 6);
        expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
        expect(h.permissions.requestCalls, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final favorite in [true, null]) {
    testWidgets(
      'fresh favorite=$favorite shows protection, allows removal, disables confirmation',
      (tester) async {
        final h = ReviewHarness();
        await h.open(tester, favorite: favorite);
        expect(find.text(h.l10n.reviewProtected), findsWidgets);
        await h.tap(tester, h.l10n.reviewPrepare);
        expect(
          find.textContaining(h.l10n.reviewSelection(0, 3, 0)),
          findsOneWidget,
        );
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, h.l10n.reviewSystemAction),
              )
              .onPressed,
          isNull,
        );
        await h.tap(tester, h.l10n.commonCancel);
        await h.tap(tester, h.l10n.reviewRemove);
        expect(find.text(h.l10n.reviewSummary(2, 200, 1)), findsOneWidget);
        expect(h.f.gateway.snapshots.single.media, isEmpty);
      },
    );
  }
  testWidgets(
    'missing fixtures cannot advance from app confirmation to the platform',
    (tester) async {
      final h = ReviewHarness();
      await h.open(tester);
      h.f.gallery.missing = true;
      await h.tap(tester, h.l10n.reviewPrepare);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.textContaining(h.l10n.reviewSelection(0, 0, 3)),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, h.l10n.reviewSystemAction),
            )
            .onPressed,
        isNull,
      );
      expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
      expect(h.f.gateway.snapshots.single.media, isEmpty);
    },
  );
  testWidgets(
    'unavailable transfer does not prepare a selection and save exit keeps the persisted review',
    (tester) async {
      final h = ReviewHarness();
      await h.open(tester, trashEnabled: false);
      final before = (await tester.runAsync(h.f.position))!.session;
      final resolves = h.f.gallery.resolves;
      expect(find.text(h.l10n.reviewNativeUnavailable), findsOneWidget);
      expect(find.text(h.l10n.reviewPrepare), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      await h.tap(tester, h.l10n.reviewSaveExit);
      expect(h.exits, 1);
      expect(h.backs, 0);
      expect(h.clears, 0);
      expect(h.f.gateway.snapshots, isEmpty);
      expect(h.f.gallery.resolves, resolves);
      final after = (await tester.runAsync(h.f.position))!.session;
      expect(after.status, before.status);
      expect(after.cursor, before.cursor);
      expect(after.revision, before.revision);
      expect((await tester.runAsync(h.f.page))!.count, 3);
      expect(await tester.runAsync(() => h.f.count('decision_event')), 3);
      expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'permission loss while preview is pending hides photos and cannot reopen a dialog',
    (tester) async {
      final h = ReviewHarness();
      final pending = Completer<Result<void>>();
      h.f.gateway.onPreview = () => pending.future;
      await h.open(tester);
      await h.tap(tester, h.l10n.reviewPrepare);
      for (var i = 0; i < 100 && h.f.gateway.snapshots.isEmpty; i++) {
        await h.idle(tester);
      }
      expect(h.f.gateway.snapshots, hasLength(1));
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, h.l10n.reviewPrepare),
            )
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(h.backs, 0);
      h.permissions.access = accessFor(PermissionState.denied);
      await h.container.read(galleryPermissionProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      pending.complete(const Success(null));
      await h.idle(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(h.f.gateway.snapshots, hasLength(1));
    },
  );
  for (final language in ['tr', 'en']) {
    for (final dark in [false, true]) {
      testWidgets('$language dark=$dark review fits 320px at 200 percent', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final h = ReviewHarness();
        await h.open(tester, language: language, dark: dark, scale: 2);
        expect(find.text(h.l10n.reviewSummary(3, 300, 1)), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
