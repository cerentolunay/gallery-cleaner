import 'dart:async';
import 'package:gallery_cleaner/features/cleaning/application/recent_session.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/navigation/launch_state_source.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/home/presentation/home_screen.dart';
import 'package:go_router/go_router.dart';

import '../features/gallery/support/fake_gallery_permission_gateway.dart';
import 'support/navigation_harness.dart';

void main() {
  late NavigationHarness h;
  setUp(() => h = NavigationHarness());

  testWidgets(
    'top navigation retains Home state and leaves task routes unobstructed',
    (tester) async {
      await h.open(tester);
      final router = h.router;
      final home = tester.element(find.byType(HomeScreen));
      final navigation = find.byKey(const ValueKey('top-navigation'));
      expect(navigation, findsOneWidget);
      expect(tester.getRect(navigation).bottom, lessThanOrEqualTo(64));
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Home'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('navigation-settings')));
      await tester.pumpAndSettle();
      expect(h.path, '/settings');
      await tester.tap(find.byKey(const ValueKey('navigation-home')));
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(HomeScreen)), same(home));
      expect(h.router, same(router));
      await tester.tap(find.text('Start cleaning'));
      await tester.pumpAndSettle();
      expect(h.path, '/filter');
      expect(navigation, findsNothing);
      expect(h.permissions.requestCalls, 0);
      expect(h.repository.forbiddenCalls, 0);
    },
  );

  testWidgets('top navigation remains reachable at narrow large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await h.open(tester, locale: 'tr');
    final navigation = find.byKey(const ValueKey('top-navigation'));
    for (final destination in ['home', 'history', 'settings']) {
      final button = find.byKey(ValueKey('navigation-$destination'));
      expect(tester.getSize(button).shortestSide, greaterThanOrEqualTo(48));
      expect(
        tester.getRect(button).bottom,
        lessThanOrEqualTo(tester.getRect(navigation).bottom),
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(h.path, '/settings');
    expect(h.permissions.requestCalls, 0);
    expect(h.repository.forbiddenCalls, 0);
  });

  testWidgets('top navigation preserves branch scroll and selected state', (
    tester,
  ) async {
    await h.open(tester, initial: '/settings');
    final settingsScroll = find.descendant(
      of: find.byType(Scaffold),
      matching: find.byType(SingleChildScrollView),
    );
    await tester.drag(settingsScroll.first, const Offset(0, -180));
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(
          find.descendant(
            of: settingsScroll.first,
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    final offset = position.pixels;
    expect(offset, greaterThan(0));
    await tester.tap(find.byKey(const ValueKey('navigation-history')));
    await tester.pumpAndSettle();
    expect(h.path, '/history');
    await tester.tap(find.byKey(const ValueKey('navigation-settings')));
    await tester.pumpAndSettle();
    expect(position.pixels, offset);
    final selected = tester.widget<Semantics>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('navigation-settings')),
            matching: find.byType(Semantics),
          )
          .first,
    );
    expect(selected.properties.selected, isTrue);
    await tester.tap(find.byKey(const ValueKey('navigation-settings')));
    await tester.pumpAndSettle();
    expect(position.pixels, offset);
  });

  testWidgets(
    'first launch shows welcome; only explicit access action requests permission',
    (tester) async {
      h.launch.snapshot = const LaunchSnapshot(welcomeCompleted: false);
      h.permissions.access = accessFor(PermissionState.denied);
      await h.open(tester);
      expect(h.path, '/welcome');
      expect(h.permissions.requestCalls, 0);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(h.path, '/permission');
      expect(h.launch.saves, 1);
      expect(h.permissions.requestCalls, 0);
      h.permissions.access = accessFor(PermissionState.authorized);
      await tester.tap(find.text('Allow access'));
      await tester.pumpAndSettle();
      expect(h.path, '/home');
      expect(h.permissions.requestCalls, 1);
    },
  );

  for (final permission in [
    PermissionState.authorized,
    PermissionState.limited,
  ]) {
    testWidgets('normal $permission launch goes home without a request', (
      tester,
    ) async {
      h.permissions.access = accessFor(permission);
      await h.open(tester);
      expect(h.path, '/home');
      expect(h.permissions.requestCalls, 0);
      expect(find.text('Sample photos: 3'), findsNothing);
    });
  }

  testWidgets('startup loading cannot flash home and failure has retry', (
    tester,
  ) async {
    final pending = Completer<Result<LaunchSnapshot>>();
    h.launch.pending = pending.future;
    await h.open(tester, settle: false);
    expect(find.text('Gallery cleanup'), findsNothing);
    pending.complete(const Failed(Failure.galleryUnavailable));
    await tester.pumpAndSettle();
    expect(h.path, '/launch');
    expect(
      find.text('The app could not load its saved state. Try again.'),
      findsOneWidget,
    );
    h.launch.pending = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(h.path, '/home');
  });

  testWidgets('welcome write failure cannot skip onboarding', (tester) async {
    h.launch.snapshot = const LaunchSnapshot(welcomeCompleted: false);
    h.launch.failSave = true;
    await h.open(tester);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(h.path, '/launch');
    expect(h.permissions.requestCalls, 0);
    h.launch.failSave = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(h.path, '/welcome');
  });

  for (final permission in [
    PermissionState.denied,
    PermissionState.restricted,
  ]) {
    testWidgets('$permission keeps editing closed and never auto-requests', (
      tester,
    ) async {
      h.permissions.access = accessFor(permission);
      await h.open(tester, initial: '/filter');
      expect(h.path, '/permission');
      expect(h.permissions.requestCalls, 0);
      await tester.pump(const Duration(seconds: 3));
      expect(h.permissions.requestCalls, 0);
      expect(h.repository.loadCalls, 0);
    });
  }

  for (final (label, path) in [
    ('Start cleaning', '/filter'),
    ('History', '/history'),
    ('Settings', '/settings'),
  ]) {
    testWidgets('$path is reachable and back returns home', (tester) async {
      await h.open(tester);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(h.path, path);
      if (path == '/filter') {
        await tester.tap(find.byTooltip('Back'));
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expect(h.path, '/home');
    });
  }

  testWidgets(
    'settings exposes limited selection controls without demanding full access',
    (tester) async {
      h.permissions.access = accessFor(PermissionState.limited);
      await h.open(tester);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Access to your photos'));
      await tester.tap(find.text('Access to your photos'));
      await tester.pumpAndSettle();
      expect(h.path, '/permission');
      expect(
        find.text('Only the photos you selected are available.'),
        findsOneWidget,
      );
      expect(find.text('Manage selected photos'), findsOneWidget);
      expect(h.permissions.requestCalls, 0);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(h.path, '/settings');
    },
  );

  testWidgets('unknown route hides raw URLs and exception details', (
    tester,
  ) async {
    await h.open(tester, initial: '/private-invalid-path');
    expect(find.text('Page unavailable'), findsOneWidget);
    expect(find.textContaining('private-invalid-path'), findsNothing);
    expect(h.repository.loadCalls, 0);
  });

  testWidgets('missing session is unavailable, never fabricated', (
    tester,
  ) async {
    await h.open(tester, initial: '/session/missing/review');
    expect(h.path, '/session-unavailable');
    expect(h.repository.resumeCalls, 0);
    expect(find.text('Session unavailable'), findsOneWidget);
  });

  testWidgets('session load exception does not expose private details', (
    tester,
  ) async {
    h.repository.throwLoad = true;
    await h.open(tester, initial: '/session/missing');
    expect(h.path, '/session-unavailable');
    expect(find.textContaining('private-database-detail'), findsNothing);
  });

  testWidgets('a mismatched returned session cannot open another session', (
    tester,
  ) async {
    h.repository.loads.add(
      Future.value(Success(session('other', CleaningSessionStatus.active))),
    );
    await h.open(tester, initial: '/session/requested');
    expect(h.path, '/session-unavailable');
  });

  testWidgets(
    'back from an active session waits for a successful persisted pause',
    (tester) async {
      h.repository.sessions['a'] = session('a', CleaningSessionStatus.active);
      final pause = Completer<Result<CleaningSession>>();
      h.repository.pendingPause = pause.future;
      await h.open(tester, initial: '/session/a');
      await tester.tap(find.byTooltip('Return to home'));
      await tester.pump();
      expect(h.path, '/session/a');
      expect(h.repository.pauseCalls, 1);
      pause.complete(Success(session('a', CleaningSessionStatus.paused)));
      await tester.pumpAndSettle();
      expect(h.path, '/home');
    },
  );

  testWidgets(
    'failed pause stays on the session and allows a deliberate retry',
    (tester) async {
      h.repository.sessions['a'] = session('a', CleaningSessionStatus.active);
      h.repository.pauseFails = true;
      await h.open(tester, initial: '/session/a');
      await tester.tap(find.byTooltip('Return to home'));
      await tester.pumpAndSettle();
      expect(h.path, '/session/a');
      expect(
        find.textContaining('session could not be paused'),
        findsOneWidget,
      );
      h.repository.pauseFails = false;
      await tester.tap(find.byTooltip('Return to home'));
      await tester.pumpAndSettle();
      expect(h.path, '/home');
      expect(h.repository.pauseCalls, 2);
    },
  );

  testWidgets(
    'back succeeds after decisions move an admitted active session to review',
    (tester) async {
      h.repository.sessions['a'] = session('a', CleaningSessionStatus.active);
      await h.open(tester, initial: '/session/a');
      h.repository.sessions['a'] = session('a', CleaningSessionStatus.review);
      h.repository.pendingPause = Future.value(
        const Failed(Failure.invalidSessionState),
      );
      await tester.tap(find.byTooltip('Return to home'));
      await tester.pumpAndSettle();
      expect(h.path, '/home');
      expect(h.repository.sessions['a']!.status, CleaningSessionStatus.review);
      expect(h.repository.pauseCalls, 1);
    },
  );

  testWidgets('system back pauses the session and returns home', (
    tester,
  ) async {
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.active);
    await h.open(tester, initial: '/session/a');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(h.path, '/home');
    expect(h.repository.pauseCalls, 1);
  });

  testWidgets(
    'session to session navigation still pauses the previous session',
    (tester) async {
      h.repository.sessions['a'] = session('a', CleaningSessionStatus.active);
      h.repository.sessions['b'] = session('b', CleaningSessionStatus.active);
      await h.open(tester, initial: '/session/a');
      h.router.go('/session/b');
      await tester.pumpAndSettle();
      expect(h.path, '/session/b');
      expect(h.repository.pauseCalls, 1);
      expect(h.repository.sessions['a']!.status, CleaningSessionStatus.paused);
    },
  );

  testWidgets('finished review back returns home without pausing it', (
    tester,
  ) async {
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.review);
    await h.open(tester, initial: '/session/a/review');
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    expect(h.path, '/home');
    expect(h.repository.pauseCalls, 0);
  });

  testWidgets(
    'leaving durable review preserves review without an invalid pause',
    (tester) async {
      h.repository.sessions['a'] = session('a', CleaningSessionStatus.review);
      await h.open(tester, initial: '/session/a/review');
      h.router.go('/home');
      await tester.pumpAndSettle();
      expect(h.path, '/home');
      expect(h.repository.pauseCalls, 0);
      expect(h.repository.sessions['a']!.status, CleaningSessionStatus.review);
    },
  );

  for (final status in [
    CleaningSessionStatus.executing,
    CleaningSessionStatus.completed,
    CleaningSessionStatus.partial,
    CleaningSessionStatus.recoveryRequired,
  ]) {
    testWidgets('$status can only open its read-only result', (tester) async {
      h.repository.sessions['a'] = session('a', status);
      await h.open(tester, initial: '/session/a/review');
      expect(h.path, '/session/a/result');
      expect(h.repository.resumeCalls, 0);
      expect(
        find.text(
          'This is a read-only result view. No system action is started.',
        ),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(h.path, '/home');
      expect(h.repository.pauseCalls, 0);
    });
  }

  testWidgets('active session cannot open a result or unvalidated review', (
    tester,
  ) async {
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.active);
    await h.open(tester, initial: '/session/a/result');
    expect(h.path, '/session/a');
    h.router.go('/session/a/review');
    await tester.pumpAndSettle();
    expect(h.path, '/session/a');
  });

  testWidgets('pending operation blocks new filter and other editing routes', (
    tester,
  ) async {
    final pending = session('a', CleaningSessionStatus.recoveryRequired);
    h.repository.sessions['a'] = pending;
    await h.open(tester);
    h.container.read(fakeBlockingProvider.notifier).set(pending);
    h.router.go('/filter');
    await tester.pumpAndSettle();
    expect(h.path, '/session/a/result');
    h.router.go('/session/other/review');
    await tester.pumpAndSettle();
    expect(h.path, '/session/a/result');
    expect(h.repository.resumeCalls, 0);
  });

  testWidgets(
    'saved unresolved operation opens read-only without photo access',
    (tester) async {
      h.launch.snapshot = const LaunchSnapshot(
        welcomeCompleted: true,
        unresolvedSessionId: 'a',
      );
      h.repository.sessions['a'] = session(
        'a',
        CleaningSessionStatus.recoveryRequired,
      );
      h.permissions.access = accessFor(PermissionState.denied);
      await h.open(tester);
      expect(h.path, '/session/a/result');
      expect(h.permissions.requestCalls, 0);
    },
  );

  testWidgets('late session load cannot navigate over a newer destination', (
    tester,
  ) async {
    await h.open(tester);
    final pending = Completer<Result<CleaningSession?>>();
    h.repository.loads.add(pending.future);
    h.router.go('/session/a');
    await tester.pump();
    h.router.go('/history');
    await tester.pumpAndSettle();
    pending.complete(Success(session('a', CleaningSessionStatus.active)));
    await tester.pumpAndSettle();
    expect(h.path, '/history');
  });

  testWidgets('revocation during a session load cannot restore the old route', (
    tester,
  ) async {
    await h.open(tester);
    final pending = Completer<Result<CleaningSession?>>();
    h.repository.loads.add(pending.future);
    h.router.go('/session/a');
    await tester.pump();
    h.permissions.access = accessFor(PermissionState.denied);
    await h.container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(h.path, '/permission');
    pending.complete(Success(session('a', CleaningSessionStatus.active)));
    await tester.pumpAndSettle();
    expect(h.path, '/permission');
  });

  testWidgets('late resume does not leave the screen the user chose instead', (
    tester,
  ) async {
    h.launch.snapshot = const LaunchSnapshot(
      welcomeCompleted: true,
      resumableSessionId: 'a',
    );
    final pending = Completer<Result<CleaningSession>>();
    h.repository.pendingResume = pending.future;
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.paused);
    await h.open(tester);
    await tester.tap(find.text('Continue session'));
    await tester.pump();
    h.router.go('/settings');
    await tester.pumpAndSettle();
    pending.complete(Success(session('a', CleaningSessionStatus.active)));
    await tester.pumpAndSettle();
    expect(h.path, '/settings');
  });

  testWidgets('resume is explicit and stale grant revision cannot navigate', (
    tester,
  ) async {
    h.launch.snapshot = const LaunchSnapshot(
      welcomeCompleted: true,
      resumableSessionId: 'a',
    );
    final pending = Completer<Result<CleaningSession>>();
    h.repository.pendingResume = pending.future;
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.paused);
    await h.open(tester);
    expect(h.repository.resumeCalls, 0);
    await tester.tap(find.text('Continue session'));
    await tester.pump();
    await h.container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    pending.complete(Success(session('a', CleaningSessionStatus.active)));
    await tester.pumpAndSettle();
    expect(h.path, '/home');
    expect(h.repository.resumeCalls, 1);
  });

  testWidgets(
    'unavailable trash offers a saved exit without a dead-end confirmation',
    (tester) async {
      h.repository.sessions['a'] = session('a', CleaningSessionStatus.review);
      await h.open(tester, initial: '/session/a/review', reviewCandidate: true);
      expect(find.text('Move to trash'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('Your candidates are saved.'), findsOneWidget);
      await tester.tap(find.text('Save and exit'));
      await tester.pumpAndSettle();
      expect(h.path, '/home');
      expect(h.repository.sessions['a']!.status, CleaningSessionStatus.review);
      expect(h.repository.pauseCalls, 0);
      expect(h.repository.forbiddenCalls, 0);
    },
  );

  testWidgets(
    'foreground refresh revokes access without a second router instance',
    (tester) async {
      await h.open(tester);
      final router = h.router;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      h.permissions.access = accessFor(PermissionState.denied);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(h.path, '/permission');
      expect(h.router, same(router));
      expect(h.permissions.requestCalls, 0);
    },
  );

  testWidgets('TR large text permission view fits a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    h.permissions.access = accessFor(PermissionState.denied);
    await h.open(tester, locale: 'tr');
    expect(find.text('Fotoğraflarına erişim izni'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion creates route pages without transitions', (
    tester,
  ) async {
    await h.open(tester);
    final navigator = tester.widget<Navigator>(find.byType(Navigator).first);
    expect(navigator.pages.every((page) => page is NoTransitionPage), isTrue);
  });
  testWidgets('repeated back while pause is pending issues one pause only', (
    tester,
  ) async {
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.active);
    final pending = Completer<Result<CleaningSession>>();
    h.repository.pendingPause = pending.future;
    await h.open(tester, initial: '/session/a');
    await tester.tap(find.byTooltip('Return to home'));
    await tester.pump();
    await tester.tap(find.byTooltip('Return to home'));
    await tester.pump();
    expect(h.repository.pauseCalls, 1);
    pending.complete(Success(session('a', CleaningSessionStatus.paused)));
    await tester.pumpAndSettle();
    expect(h.path, '/home');
  });

  testWidgets('late pause cannot override a newer chosen destination', (
    tester,
  ) async {
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.active);
    final pending = Completer<Result<CleaningSession>>();
    h.repository.pendingPause = pending.future;
    await h.open(tester, initial: '/session/a');
    h.router.go('/home');
    await tester.pump();
    h.router.go('/history');
    await tester.pump();
    pending.complete(Success(session('a', CleaningSessionStatus.paused)));
    await tester.pumpAndSettle();
    expect(h.path, '/history');
    expect(h.repository.pauseCalls, 1);
  });

  testWidgets('late pause cannot override revocation redirect', (tester) async {
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.active);
    final pending = Completer<Result<CleaningSession>>();
    h.repository.pendingPause = pending.future;
    await h.open(tester, initial: '/session/a');
    h.router.go('/home');
    await tester.pump();
    h.permissions.access = accessFor(PermissionState.denied);
    await h.container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(h.path, '/permission');
    pending.complete(Success(session('a', CleaningSessionStatus.paused)));
    await tester.pumpAndSettle();
    expect(h.path, '/permission');
  });

  testWidgets('explicit successful resume opens the validated session', (
    tester,
  ) async {
    h.launch.snapshot = const LaunchSnapshot(
      welcomeCompleted: true,
      resumableSessionId: 'a',
    );
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.paused);
    await h.open(tester);
    expect(h.repository.resumeCalls, 0);
    await tester.tap(find.text('Continue session'));
    await tester.pumpAndSettle();
    expect(h.path, '/session/a');
    expect(h.repository.resumeCalls, 1);
  });

  testWidgets(
    'resume honors a saved review status instead of guessing a swipe route',
    (tester) async {
      h.launch.snapshot = const LaunchSnapshot(
        welcomeCompleted: true,
        resumableSessionId: 'a',
      );
      final value = session('a', CleaningSessionStatus.review);
      h.repository.sessions['a'] = value;
      h.repository.pendingResume = Future.value(Success(value));
      await h.open(tester);
      await tester.tap(find.text('Continue session'));
      await tester.pumpAndSettle();
      expect(h.path, '/session/a/review');
      expect(h.repository.resumeCalls, 1);
    },
  );

  testWidgets('denied edit deep link does not even load session metadata', (
    tester,
  ) async {
    h.permissions.access = accessFor(PermissionState.denied);
    await h.open(tester, initial: '/session/a/review');
    expect(h.path, '/permission');
    expect(h.repository.loadCalls, 0);
  });

  testWidgets('revocation closes review without presenting a trash action', (
    tester,
  ) async {
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.review);
    await h.open(tester, initial: '/session/a/review', reviewCandidate: true);
    expect(find.text('Move to trash'), findsNothing);
    h.permissions.access = accessFor(PermissionState.denied);
    await h.container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(h.path, '/permission');
    expect(find.byType(AlertDialog), findsNothing);
  });
  testWidgets(
    'multiple newer session intents cannot evict the current pending exit guard',
    (tester) async {
      for (final id in ['a', 'b', 'c']) {
        h.repository.sessions[id] = session(id, CleaningSessionStatus.active);
      }
      final pending = Completer<Result<CleaningSession>>();
      h.repository.pendingPause = pending.future;
      await h.open(tester, initial: '/session/a');
      h.router.go('/session/b');
      await tester.pump();
      await tester.pump();
      h.router.go('/session/c');
      await tester.pump();
      await tester.pump();
      expect(h.path, '/session/a');
      expect(h.repository.pauseCalls, 1);
      pending.complete(Success(session('a', CleaningSessionStatus.paused)));
      await tester.pumpAndSettle();
      expect(h.path, '/session/c');
    },
  );
  testWidgets(
    'a completed operation snapshot does not block an explicit resume',
    (tester) async {
      h.launch.snapshot = const LaunchSnapshot(
        welcomeCompleted: true,
        resumableSessionId: 'a',
      );
      h.repository.sessions['a'] = session('a', CleaningSessionStatus.paused);
      await h.open(tester);
      h.container
          .read(fakeBlockingProvider.notifier)
          .set(session('old', CleaningSessionStatus.completed));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue session'));
      await tester.pumpAndSettle();
      expect(h.path, '/session/a');
      expect(h.repository.resumeCalls, 1);
    },
  );
  for (final locale in ['tr', 'en']) {
    testWidgets(
      'welcome explains trash-only behavior and gallery retention in $locale',
      (tester) async {
        h.launch.snapshot = const LaunchSnapshot(welcomeCompleted: false);
        await h.open(tester, locale: locale);
        for (var page = 0; page < 2; page++) {
          await tester.tap(find.text(locale == 'tr' ? 'Devam' : 'Continue'));
          await tester.pumpAndSettle();
        }
        expect(
          find.text(
            locale == 'tr'
                ? 'Bu uygulama fotoğrafları kalıcı olarak silmez. Onayladıklarını sistemin çöp kutusuna taşır.'
                : 'This app never permanently deletes your photos. Confirmed selections are moved to the system trash.',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            locale == 'tr'
                ? 'Çöp kutusundaki saklama ve geri yükleme kurallarını cihazın galerisi belirler.'
                : "Your device's gallery controls trash retention and restoration.",
          ),
          findsOneWidget,
        );
        expect(h.permissions.requestCalls, 0);
      },
    );
  }
  testWidgets('fast double start pushes exactly one filter route', (
    tester,
  ) async {
    await h.open(tester);
    await tester.tap(find.text('Start cleaning'));
    await tester.tap(find.text('Start cleaning'));
    await tester.pumpAndSettle();
    expect(h.path, '/filter');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(h.path, '/home');
  });

  testWidgets('a replaced Home reference fences a late resume result', (
    tester,
  ) async {
    h.launch.snapshot = const LaunchSnapshot(
      welcomeCompleted: true,
      resumableSessionId: 'a',
    );
    h.repository.sessions['a'] = session('a', CleaningSessionStatus.paused);
    h.repository.sessions['b'] = session('b', CleaningSessionStatus.paused);
    final pending = Completer<Result<CleaningSession>>();
    h.repository.pendingResume = pending.future;
    await h.open(tester);
    await tester.tap(find.text('Continue session'));
    await tester.tap(find.text('Continue session'));
    expect(h.repository.resumeCalls, 1);
    h.container.read(recentSessionProvider.notifier).remember('b');
    await tester.pump();
    pending.complete(Success(session('a', CleaningSessionStatus.active)));
    await tester.pumpAndSettle();
    expect(h.path, '/home');
    expect(h.repository.resumeCalls, 1);
  });
}
