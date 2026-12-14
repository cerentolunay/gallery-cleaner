import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_snapshot.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/swipe_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/photo_card.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import '../../gallery/support/fake_gallery_permission_gateway.dart';
import 'decision_fixture.dart';
import 'swipe_fixture.dart';

/// Real product controller + Drift writer + SQLite. Only gallery/permission
/// ports and photo bytes are synthetic; no native gallery or trash API exists.
Future<void> runDecisionScreenScenario(
  WidgetTester tester,
  DecisionFixture f,
  Uint8List image, {
  String language = 'en',
  bool verifyUndo = false,
}) async {
  await tester.runAsync(f.start);
  f.gallery.preview = image;
  final permissions = FakeGalleryPermissionGateway()
    ..access = accessFor(PermissionState.authorized);
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(f.db),
      sessionRepositoryProvider.overrideWithValue(f.sessions),
      galleryRepositoryProvider.overrideWithValue(f.gallery),
      galleryPermissionGatewayProvider.overrideWithValue(permissions),
    ],
  );
  Future<void> idle() async {
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pumpAndSettle();
      if (!container.read(swipeControllerProvider).busy &&
          !container
              .read(swipeSnapshotProvider('decision-fixture-session'))
              .isLoading) {
        return;
      }
    }
    fail('Synthetic decision screen did not settle');
  }

  try {
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: GalleryTheme.light,
          locale: Locale(language),
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: SwipeScreen(
            sessionId: 'decision-fixture-session',
            onBack: () {},
          ),
        ),
      ),
    );
    await idle();
    await tester.runAsync(
      () => precacheImage(
        MemoryImage(image),
        tester.element(find.byType(PhotoCard)),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = GalleryLocalizations.of(
      tester.element(find.byType(SwipeScreen)),
    );
    Future<void> photoReady() async {
      for (var attempt = 0; attempt < 100; attempt++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pumpAndSettle();
        if (photoDecisionReady(tester)) {
          return;
        }
      }
      fail('Committed next photo did not become actionable');
    }

    Future<void> tap(String label) async {
      if (label == l10n.swpAction1) {
        await photoReady();
        await swipePhoto(tester);
        await idle();
        return;
      }
      final target = label == l10n.swpAction3
          ? find.byTooltip(label)
          : find.text(label).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await idle();
    }

    // Force failure after the event and item writes, then explicitly retry the
    // same command. No cursor advance is allowed for the rolled-back attempt.
    await tester.runAsync(
      () => f.db.customStatement(
        'CREATE TEMP TRIGGER fixture_abort BEFORE UPDATE ON cleaning_session '
        "BEGIN SELECT RAISE(ABORT, 'synthetic failure'); END",
      ),
    );
    await tap(l10n.swpAction1);
    expect(container.read(swipeControllerProvider).retry, isNotNull);
    expect(await tester.runAsync(() => f.count('decision_event')), 0);
    expect((await tester.runAsync(f.position))!.session.cursor, 0);
    await tester.runAsync(
      () => f.db.customStatement('DROP TRIGGER fixture_abort'),
    );
    await tap(l10n.commonRetry);
    expect(await tester.runAsync(() => f.count('decision_event')), 1);
    expect((await tester.runAsync(f.position))!.session.cursor, 1);
    // The next card is only exposed after the real transaction commits.
    await photoReady();
    final gesture = find.byKey(const ValueKey('swipe-gesture'));
    await tester.ensureVisible(gesture);
    await tester.pumpAndSettle();
    await tester.timedDrag(
      gesture,
      Offset(-tester.getSize(gesture).width * .6, 0),
      const Duration(milliseconds: 700),
    );
    await idle();
    expect((await tester.runAsync(f.position))!.session.cursor, 2);
    await tap(l10n.swpAction1);
    final finalPosition = (await tester.runAsync(f.position))!;
    expect(finalPosition.session.cursor, isNull);
    expect(finalPosition.session.revision, 3);
    expect(finalPosition.session.status, CleaningSessionStatus.review);
    expect(await tester.runAsync(() => f.count('decision_event')), 3);
    final rows = await tester.runAsync(
      () => f.db.select(f.db.sessionItems).get(),
    );
    expect(rows!.map((r) => r.decision), ['keep', 'candidate', 'keep']);
    expect(await tester.runAsync(() => f.count('trash_operation')), 0);
    expect(
      await tester.runAsync(
        () => f.db.customSelect('PRAGMA foreign_key_check').get(),
      ),
      isEmpty,
    );
    if (verifyUndo) {
      Future<void> undoReady() async {
        for (var attempt = 0; attempt < 100; attempt++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pumpAndSettle();
          final button = find.widgetWithIcon(IconButton, Icons.undo);
          if (button.evaluate().isNotEmpty &&
              tester.widget<IconButton>(button).onPressed != null) {
            return;
          }
        }
        fail('Undo did not become available for the committed decision');
      }

      await undoReady();
      await tester.runAsync(
        () => f.db.customStatement(
          'CREATE TEMP TRIGGER fixture_undo_abort BEFORE UPDATE ON cleaning_session '
          "BEGIN SELECT RAISE(ABORT, 'synthetic undo failure'); END",
        ),
      );
      await tap(l10n.swpAction3);
      expect(container.read(swipeControllerProvider).undoRetry, isNotNull);
      expect(await tester.runAsync(() => f.count('decision_event')), 3);
      expect((await tester.runAsync(f.position))!.session.cursor, isNull);
      expect(
        (await tester.runAsync(f.position))!.session.status,
        CleaningSessionStatus.review,
      );
      await tester.runAsync(
        () => f.db.customStatement('DROP TRIGGER fixture_undo_abort'),
      );
      await tap(l10n.commonRetry);
      await photoReady();
      var restored = (await tester.runAsync(f.position))!;
      expect(restored.session.cursor, 2);
      expect(restored.session.status, CleaningSessionStatus.active);
      expect(restored.session.revision, 4);
      expect(find.byType(PhotoCard), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      await undoReady();
      await tap(l10n.swpAction3);
      await photoReady();
      restored = (await tester.runAsync(f.position))!;
      expect(restored.session.cursor, 1);
      expect(restored.session.revision, 5);
      final events = await tester.runAsync(
        () => f.db.select(f.db.decisionEvents).get(),
      );
      expect(events!.length, 5);
      expect(events.where((e) => e.undoTarget == null).length, 3);
      expect(events.where((e) => e.undoTarget != null).length, 2);
      final items = await tester.runAsync(
        () => f.db.select(f.db.sessionItems).get(),
      );
      expect(items!.map((e) => e.decision), ['keep', null, null]);
    }
    expect(permissions.requestCalls, 0);
    expect(tester.takeException(), isNull);
  } finally {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    container.dispose();
  }
}
