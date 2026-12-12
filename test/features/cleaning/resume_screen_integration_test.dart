import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/navigation/launch_controller.dart';
import 'package:gallery_cleaner/app/navigation/launch_state_source.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/recent_session.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/swipe_screen.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_recovery_providers.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/home/application/home_overview.dart';
import 'package:gallery_cleaner/features/home/presentation/home_screen.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'support/decision_fixture.dart';

Future<void> _waitFor(WidgetTester tester, bool Function() ready) async {
  for (var attempt = 0; attempt < 200; attempt++) {
    await tester.pump();
    if (ready()) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  }
  fail('Synthetic persisted resume did not reach the expected state');
}

final class _ResumeScreenFixture {
  final db = DecisionFixture();
  final permissions = FakeGalleryPermissionGateway()
    ..access = accessFor(PermissionState.authorized);
  late ProviderContainer container;
  int nativeCalls = 0;
  String get path => container.read(appRouterProvider).state.uri.path;

  Future<void> open(
    WidgetTester tester, {
    bool missing = false,
    bool directSession = false,
  }) async {
    await tester.runAsync(db.start);
    if (!directSession) {
      await tester.runAsync(
        () => db.sessions.transition(
          'decision-fixture-session',
          SessionTransition.pause,
          expectedRevision: 0,
        ),
      );
    }
    db.gallery.missing = missing;
    final welcome = MemoryLaunchStateSource();
    await welcome.completeWelcome();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db.db),
        sessionRepositoryProvider.overrideWithValue(db.sessions),
        welcomeStateSourceProvider.overrideWithValue(welcome),
        galleryRepositoryProvider.overrideWithValue(db.gallery),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        initialAppLocationProvider.overrideWithValue(
          directSession ? '/session/decision-fixture-session' : '/home',
        ),
      ],
    );
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.gallery/platform.v1'),
      (_) async {
        nativeCalls++;
        throw StateError('Resume must not call native trash');
      },
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const GalleryCleanerApp(locale: Locale('en')),
      ),
    );
    await _waitFor(
      tester,
      () =>
          container.read(trashRecoveryControllerProvider).checked &&
          !container.read(trashRecoveryControllerProvider).busy &&
          (directSession
              ? find.byType(SwipeScreen).evaluate().isNotEmpty
              : find.text('Continue session').evaluate().isNotEmpty),
    );
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    container.dispose();
    await tester.runAsync(db.close);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.gallery/platform.v1'),
      null,
    );
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
  }

  void expectPrivatePortsUntouched() {
    expect(nativeCalls, 0);
    expect(permissions.requestCalls, 0);
    expect(permissions.manageCalls, 0);
    expect(permissions.settingsCalls, 0);
  }
}

void main() {
  testWidgets(
    'Home resume stays current across frames and navigates after the recent hint rebuilds',
    (tester) async {
      final f = _ResumeScreenFixture();
      try {
        await f.open(tester);
        final hintBefore = f.container.read(homeSessionHintProvider);
        final entered = Completer<void>();
        final pending = Completer<Result<MediaRef?>>();
        f.db.gallery.onResolve = (_) {
          if (!entered.isCompleted) entered.complete();
          return pending.future;
        };
        await tester.tap(find.text('Continue session'));
        await _waitFor(tester, () => entered.isCompleted);
        // Home does not watch galleryReadScopeProvider. The production resume
        // action must retain its scope while its native metadata read is pending.
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        expect(f.container.read(swipeControllerProvider).busy, isTrue);
        final original = (await tester.runAsync(f.db.position))!;
        pending.complete(Success(original.current));
        await _waitFor(
          tester,
          () =>
              f.path == '/session/decision-fixture-session' &&
              !f.container.read(swipeControllerProvider).busy,
        );
        expect(
          f.container.read(recentSessionProvider)?.id,
          'decision-fixture-session',
        );
        expect(
          identical(hintBefore, f.container.read(homeSessionHintProvider)),
          isFalse,
        );
        expect(
          (await tester.runAsync(f.db.position))!.session.status,
          CleaningSessionStatus.active,
        );
        expect(await tester.runAsync(() => f.db.count('decision_event')), 0);
        expect(await tester.runAsync(() => f.db.count('trash_operation')), 0);
        f.expectPrivatePortsUntouched();
        expect(tester.takeException(), isNull);
      } finally {
        await f.close(tester);
      }
    },
  );

  testWidgets(
    'a gallery epoch change while Home resume awaits cannot skip or navigate',
    (tester) async {
      final f = _ResumeScreenFixture();
      try {
        await f.open(tester);
        final before = (await tester.runAsync(f.db.position))!;
        final entered = Completer<void>();
        final pending = Completer<Result<MediaRef?>>();
        f.db.gallery.onResolve = (_) {
          entered.complete();
          return pending.future;
        };
        await tester.tap(find.text('Continue session'));
        await _waitFor(tester, () => entered.isCompleted);
        f.db.gallery.changes.add(null);
        await tester.pump();
        pending.complete(const Success(null));
        await _waitFor(
          tester,
          () => !f.container.read(swipeControllerProvider).busy,
        );
        expect(f.path, '/home');
        expect(find.byType(HomeScreen), findsOneWidget);
        final after = (await tester.runAsync(f.db.position))!;
        expect(after.session.cursor, before.session.cursor);
        expect(after.session.revision, before.session.revision);
        expect(after.session.status, CleaningSessionStatus.paused);
        expect(await tester.runAsync(() => f.db.count('decision_event')), 0);
        f.expectPrivatePortsUntouched();
        expect(tester.takeException(), isNull);
      } finally {
        await f.close(tester);
      }
    },
  );

  testWidgets(
    'explicit Swipe unavailable action reaches Review with NULL decisions preserved',
    (tester) async {
      final f = _ResumeScreenFixture();
      try {
        await f.open(tester, missing: true, directSession: true);
        final l10n = GalleryLocalizations.of(
          tester.element(find.byType(SwipeScreen)),
        );
        await _waitFor(
          tester,
          () => find.text(l10n.savedSessionSkip).evaluate().isNotEmpty,
        );
        final skip = find.text(l10n.savedSessionSkip);
        await tester.ensureVisible(skip);
        await tester.tap(skip);
        await _waitFor(
          tester,
          () =>
              !f.container.read(swipeControllerProvider).busy &&
              find.text(l10n.sessionReadOnly).evaluate().isNotEmpty,
        );
        final position = (await tester.runAsync(f.db.position))!;
        expect(position.session.status, CleaningSessionStatus.review);
        expect(position.session.cursor, isNull);
        expect(position.total, 3);
        final items = await tester.runAsync(
          () => f.db.db.select(f.db.db.sessionItems).get(),
        );
        expect(items, hasLength(3));
        expect(items!.every((row) => row.decision == null), isTrue);
        expect(await tester.runAsync(() => f.db.count('decision_event')), 0);
        expect(await tester.runAsync(() => f.db.count('trash_operation')), 0);
        f.expectPrivatePortsUntouched();
        expect(tester.takeException(), isNull);
      } finally {
        await f.close(tester);
      }
    },
  );
}
