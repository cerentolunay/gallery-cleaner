import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/navigation/launch_controller.dart';
import 'package:gallery_cleaner/app/navigation/launch_state_source.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/recent_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_albums_provider.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/home/application/home_overview.dart';
import 'package:gallery_cleaner/features/home/presentation/home_screen.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import '../../app/support/navigation_harness.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';

SessionPosition position(
  String id, {
  CleaningSessionStatus status = CleaningSessionStatus.paused,
  int total = 17,
  int? ordinal = 4,
  bool album = false,
}) => SessionPosition(
  session: CleaningSession(
    id: id,
    filter: GalleryFilter(albumId: album ? 'synthetic-private-album-id' : null),
    status: status,
    revision: 1,
    cursor: ordinal,
    createdAt: DateTime.utc(2026, 12, 11),
    updatedAt: DateTime.utc(2026, 12, 11),
  ),
  current: null,
  ordinal: ordinal,
  total: total,
);

class HomeHarness {
  final permissions = FakeGalleryPermissionGateway()
    ..access = accessFor(PermissionState.authorized);
  final launch = FakeLaunchSource();
  late ProviderContainer container;
  HomeSessionLookup lookup = (id) async => Success(position(id));
  int reads = 0;
  int starts = 0;
  int history = 0;
  int settings = 0;
  int access = 0;
  int albumStarts = 0;
  int dateStarts = 0;
  List<GalleryAlbum> albums = const [];
  final resumed = <String>[];
  final viewed = <String>[];

  Future<void> open(
    WidgetTester tester, {
    String? id,
    String locale = 'en',
    double scale = 1,
    bool dark = false,
    bool busy = false,
    bool settle = true,
    bool hasShellNavigation = false,
  }) async {
    container = ProviderContainer(
      overrides: [
        launchStateSourceProvider.overrideWithValue(launch),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        homeSessionLookupProvider.overrideWithValue((id) {
          reads++;
          return lookup(id);
        }),
        galleryAlbumsProvider.overrideWith((ref) async => albums),
      ],
    );
    addTearDown(container.dispose);
    await container.read(galleryPermissionProvider.notifier).refresh();
    if (id != null) container.read(recentSessionProvider.notifier).remember(id);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: Locale(locale),
          theme: dark ? GalleryTheme.dark : GalleryTheme.light,
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: HomeScreen(
            onStart: () => starts++,
            onHistory: () => history++,
            onSettings: () => settings++,
            onPermission: () => access++,
            onResume: resumed.add,
            onReadOnly: viewed.add,
            busy: busy,
            onAlbums: () => albumStarts++,
            onDate: () => dateStarts++,
            hasShellNavigation: hasShellNavigation,
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
    });
  }
}

void main() {
  late HomeHarness h;
  setUp(() => h = HomeHarness());

  testWidgets('shell Home uses its intro without a duplicate page header', (
    tester,
  ) async {
    await h.open(tester, hasShellNavigation: true);
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Home'), findsNothing);
  });

  testWidgets('shell Home retains limited-photo controls beside its intro', (
    tester,
  ) async {
    h.permissions.access = accessFor(PermissionState.limited);
    await h.open(tester, hasShellNavigation: true);
    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await tester.pumpAndSettle();
    expect(find.text('History'), findsNothing);
    expect(find.text('Settings'), findsNothing);
    await tester.tap(find.text('Manage selected photos'));
    await tester.pumpAndSettle();
    expect(h.access, 1);
  });

  testWidgets('archive uses the real aggregate count and supported shortcuts', (
    tester,
  ) async {
    h.albums = const [
      GalleryAlbum(
        id: 'all-fixtures',
        name: 'All',
        assetCount: 12,
        isAll: true,
      ),
      GalleryAlbum(
        id: 'overlapping-fixtures',
        name: 'Fixture album',
        assetCount: 9,
      ),
    ];
    await h.open(tester, hasShellNavigation: true);
    expect(find.text('12 photos'), findsOneWidget);
    expect(find.text('21 photos'), findsNothing);
    expect(find.text('Accessible photos'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-menu')), findsNothing);
    await tester.ensureVisible(find.text('Albums'));
    await tester.tap(find.text('Albums'));
    await tester.ensureVisible(find.text('Date'));
    await tester.tap(find.text('Date'));
    expect([h.albumStarts, h.dateStarts], [1, 1]);
    h.permissions.access = accessFor(PermissionState.denied);
    await h.container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(find.text('12 photos'), findsNothing);
    expect(find.text('Albums'), findsNothing);
  });

  testWidgets('album counts are not summed when an aggregate is unavailable', (
    tester,
  ) async {
    h.albums = const [
      GalleryAlbum(id: 'fixtures', name: 'Fixture album', assetCount: 9),
    ];
    await h.open(tester);
    expect(find.text('9 photos'), findsNothing);
    expect(find.text('Accessible photos'), findsNothing);
  });

  testWidgets(
    'new home does not open session storage or invent gallery counts',
    (tester) async {
      h.lookup = (_) => throw StateError('Must stay lazy');
      await h.open(tester);
      expect(h.reads, 0);
      expect(find.text('Continue session'), findsNothing);
      expect(find.textContaining('photos in this session'), findsNothing);
      expect(
        find.widgetWithText(FilledButton, 'Start cleaning'),
        findsOneWidget,
      );
      await tester.tap(find.text('Start cleaning'));
      expect(find.text('History'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('home-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      expect([h.starts, h.history, h.settings], [1, 1, 1]);
      expect(h.permissions.requestCalls, 0);
    },
  );

  testWidgets(
    'paused card shows persisted count and current position, not reviewed count',
    (tester) async {
      h.lookup = (id) async => Success(position(id, album: true));
      await h.open(tester, id: 'fixture-session');
      expect(find.text('Paused session'), findsOneWidget);
      expect(
        find.textContaining('17 photos in this session\nPhoto 5 of 17'),
        findsOneWidget,
      );
      expect(find.textContaining('Your selected album'), findsOneWidget);
      expect(find.textContaining('synthetic-private-album-id'), findsNothing);
      expect(
        find.widgetWithText(FilledButton, 'Continue session'),
        findsOneWidget,
      );
      expect(find.text('Start cleaning'), findsNothing);
      await tester.tap(find.text('Continue session'));
      expect(h.resumed, ['fixture-session']);
    },
  );

  for (final status in [
    CleaningSessionStatus.active,
    CleaningSessionStatus.review,
  ]) {
    testWidgets('$status keeps an explicit resume action', (tester) async {
      h.lookup = (id) async => Success(position(id, status: status));
      await h.open(tester, id: 'fixture-session');
      await tester.tap(find.text('Continue session'));
      expect(h.resumed, ['fixture-session']);
      expect(h.viewed, isEmpty);
    });
  }

  testWidgets(
    'review of the last photo keeps resume primary and offers a new session on Home',
    (tester) async {
      h.lookup = (id) async => Success(
        position(id, status: CleaningSessionStatus.review, ordinal: null),
      );
      await h.open(tester, id: 'fixture-session');
      expect(
        find.widgetWithText(FilledButton, 'Continue session'),
        findsOneWidget,
      );
      expect(find.text('Start cleaning'), findsNothing);
      expect(find.widgetWithText(TextButton, 'New session'), findsOneWidget);
      await tester.tap(find.text('New session'));
      await tester.pumpAndSettle();
      expect(h.starts, 1);
      expect(h.resumed, isEmpty);
    },
  );

  for (final status in [
    CleaningSessionStatus.executing,
    CleaningSessionStatus.recoveryRequired,
    CleaningSessionStatus.completed,
    CleaningSessionStatus.partial,
  ]) {
    testWidgets('$status is read only; pending operations also disable start', (
      tester,
    ) async {
      h.lookup = (id) async => Success(position(id, status: status));
      await h.open(tester, id: 'fixture-session');
      expect(find.text('Continue session'), findsNothing);
      await tester.tap(find.text('View session'));
      expect(h.viewed, ['fixture-session']);
      expect(h.resumed, isEmpty);
      final start = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Start cleaning'),
      );
      expect(
        start.onPressed == null,
        status == CleaningSessionStatus.executing ||
            status == CleaningSessionStatus.recoveryRequired,
      );
    });
  }

  testWidgets(
    'unknown cursor is described without guessing a first or reviewed count',
    (tester) async {
      h.lookup = (id) async => Success(position(id, ordinal: null));
      await h.open(tester, id: 'fixture-session');
      expect(
        find.textContaining('Current position is unavailable.'),
        findsOneWidget,
      );
      expect(find.textContaining('Photo 1 of'), findsNothing);
    },
  );

  testWidgets('an empty persisted snapshot uses an honest empty count', (
    tester,
  ) async {
    h.lookup = (id) async => Success(position(id, total: 0, ordinal: null));
    await h.open(tester, id: 'fixture-session');
    expect(find.textContaining('No photos in this session'), findsOneWidget);
    expect(find.textContaining('Photo 1 of 0'), findsNothing);
  });

  testWidgets('loading disables start and never shows old session data', (
    tester,
  ) async {
    final pending = Completer<Result<SessionPosition?>>();
    h.lookup = (_) => pending.future;
    await h.open(tester, id: 'fixture-session', settle: false);
    await tester.pumpAndSettle();
    expect(find.text('Loading your session…'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Start cleaning'),
          )
          .onPressed,
      isNull,
    );
    pending.complete(Success(position('fixture-session')));
    await tester.pumpAndSettle();
    expect(find.text('Paused session'), findsOneWidget);
  });

  testWidgets(
    'safe error can explicitly retry without leaking private errors',
    (tester) async {
      h.lookup = (_) async => throw StateError('private-db-path');
      await h.open(tester, id: 'fixture-session');
      expect(
        find.text('The saved session could not be loaded. Try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('private-db-path'), findsNothing);
      h.lookup = (id) async => Success(position(id));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(h.reads, 2);
      expect(find.text('Paused session'), findsOneWidget);
    },
  );

  testWidgets('mismatched session identity never enables resume', (
    tester,
  ) async {
    h.lookup = (_) async => Success(position('different-fixture'));
    await h.open(tester, id: 'fixture-session');
    expect(find.text('Continue session'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('missing session is distinct from an empty gallery', (
    tester,
  ) async {
    h.lookup = (_) async => const Success(null);
    await h.open(tester, id: 'fixture-session');
    expect(
      find.text(
        'This saved session is unavailable. You can start a new session.',
      ),
      findsOneWidget,
    );
    expect(find.text('Continue session'), findsNothing);
    await tester.tap(find.text('Start cleaning'));
    expect(h.starts, 1);
  });

  testWidgets('late old-session result cannot replace the newer card', (
    tester,
  ) async {
    final old = Completer<Result<SessionPosition?>>();
    h.lookup = (id) => id == 'old-fixture'
        ? old.future
        : Future.value(Success(position(id, total: 9)));
    await h.open(tester, id: 'old-fixture', settle: false);
    h.container.read(recentSessionProvider.notifier).remember('new-fixture');
    await tester.pumpAndSettle();
    old.complete(Success(position('old-fixture', total: 99)));
    await tester.pumpAndSettle();
    expect(find.textContaining('9 photos in this session'), findsOneWidget);
    expect(find.textContaining('99 photos'), findsNothing);
    await tester.tap(find.text('Continue session'));
    expect(h.resumed, ['new-fixture']);
  });

  testWidgets(
    'remembering a paused session again refreshes its real projection',
    (tester) async {
      var total = 5;
      h.lookup = (id) async => Success(position(id, total: total));
      await h.open(tester, id: 'fixture-session');
      total = 7;
      h.container
          .read(recentSessionProvider.notifier)
          .remember('fixture-session');
      await tester.pumpAndSettle();
      expect(h.reads, 2);
      expect(find.textContaining('7 photos in this session'), findsOneWidget);
    },
  );

  testWidgets(
    'permission loss hides the card immediately and late IO stays hidden',
    (tester) async {
      final pending = Completer<Result<SessionPosition?>>();
      h.lookup = (_) => pending.future;
      await h.open(tester, id: 'fixture-session', settle: false);
      h.permissions.access = accessFor(PermissionState.denied);
      await h.container.read(galleryPermissionProvider.notifier).refresh();
      pending.complete(Success(position('fixture-session')));
      await tester.pumpAndSettle();
      expect(find.text('Paused session'), findsNothing);
      expect(find.text('Start cleaning'), findsNothing);
      expect(
        find.textContaining('Photo access is unavailable.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Access to your photos'));
      expect(h.access, 1);
      expect(h.permissions.requestCalls, 0);
    },
  );

  testWidgets('limited access is explicit and management is a user action', (
    tester,
  ) async {
    h.permissions.access = accessFor(PermissionState.limited);
    await h.open(tester);
    expect(
      find.text('Only the photos you selected are available.'),
      findsOneWidget,
    );
    expect(find.text('Manage selected photos'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('home-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage selected photos'));
    await tester.pumpAndSettle();
    expect(h.access, 1);
    expect(h.permissions.manageCalls, 0);
  });

  testWidgets('unresolved hint still blocks new work if its metadata fails', (
    tester,
  ) async {
    h.launch.snapshot = const LaunchSnapshot(
      welcomeCompleted: true,
      unresolvedSessionId: 'blocked-fixture',
    );
    h.lookup = (_) async => const Failed(Failure.storageUnavailable);
    await h.open(tester);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Start cleaning'),
          )
          .onPressed,
      isNull,
    );
    await tester.ensureVisible(find.text('View session'));
    await tester.tap(find.text('View session'));
    expect(h.viewed, ['blocked-fixture']);
    expect(h.resumed, isEmpty);
  });

  testWidgets('busy card disables repeat activation and start', (tester) async {
    await h.open(tester, id: 'fixture-session', busy: true);
    expect(find.text('Start cleaning'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Continue session'),
          )
          .onPressed,
      isNull,
    );
  });

  for (final locale in ['tr', 'en']) {
    for (final dark in [false, true]) {
      testWidgets(
        '$locale / dark=$dark / 320px / 200% text / reduced motion is scrollable',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final semantics = tester.ensureSemantics();

          await h.open(
            tester,
            id: 'fixture-session',
            locale: locale,
            dark: dark,
            scale: 2,
          );
          final resume = find.text(
            locale == 'tr' ? 'Oturuma devam et' : 'Continue session',
          );
          await tester.ensureVisible(resume);
          await tester.pumpAndSettle();
          final node = tester.getSemantics(
            find
                .ancestor(of: resume, matching: find.byType(FilledButton))
                .first,
          );
          expect(node.getSemanticsData().flagsCollection.isButton, isTrue);
          await tester.tap(resume);
          expect(h.resumed, ['fixture-session']);
          final settings = find.text(locale == 'tr' ? 'Ayarlar' : 'Settings');
          await tester.tap(find.byKey(const ValueKey('home-menu')));
          await tester.pumpAndSettle();
          await tester.tap(settings);
          await tester.pumpAndSettle();
          expect(h.settings, 1);
          semantics.dispose();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
