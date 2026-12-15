import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/gallery/presentation/filter_screen.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import 'support/controlled_gallery_repository.dart';
import 'support/fake_gallery_permission_gateway.dart';

class FilterRepository extends ControlledGalleryRepository {
  List<GalleryAlbum> albums = const [
    GalleryAlbum(id: 'camera', name: 'Camera'),
    GalleryAlbum(id: 'screenshots', name: 'Screenshots'),
  ];
  final albumReplies = Queue<Future<Result<List<GalleryAlbum>>>>();
  final filters = <GalleryFilter>[];
  final cursors = <MediaId?>[];
  final limits = <int>[];
  var albumCalls = 0;
  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() {
    albumCalls++;
    return albumReplies.isEmpty
        ? Future.value(Success(albums))
        : albumReplies.removeFirst();
  }

  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) {
    filters.add(filter);
    cursors.add(cursor);
    limits.add(limit);
    return super.pageAssets(filter: filter, cursor: cursor, limit: limit);
  }
}

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;
  late FilterRepository repository;
  late FakeGalleryPermissionGateway permissions;
  late ProviderContainer container;
  var backCalls = 0;
  setUp(() {
    backCalls = 0;
    repository = FilterRepository();
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    container = ProviderContainer(
      overrides: [
        galleryRepositoryProvider.overrideWithValue(repository),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await repository.changes.close();
  });
  Future<void> open(
    WidgetTester tester, {
    String locale = 'en',
    bool dark = false,
    double scale = 1,
    bool settle = true,
    PhotoSelectionTab initialTab = PhotoSelectionTab.all,
  }) async {
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: dark ? GalleryTheme.dark : GalleryTheme.light,
          locale: Locale(locale),
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          home: FilterScreen(onBack: () => backCalls++, initialTab: initialTab),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  Future<void> select(WidgetTester tester, String current, String next) async {
    if (current == 'All accessible photos') {
      await tester.ensureVisible(find.text('Album'));
      await tester.tap(find.text('Album'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(next));
      await tester.tap(find.text(next));
      await tester.pumpAndSettle();
      return;
    }
    if (current == 'All dates' || current == 'Tüm tarihler') {
      final tab = find.descendant(
        of: find.byType(SegmentedButton<PhotoSelectionTab>),
        matching: find.text(current == 'All dates' ? 'Date' : 'Tarih'),
      );
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text(current).first);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text(current).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(next).last);
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> apply(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Show photos'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Show photos'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'album shortcut opens real counts and bounded covers before preview',
    (tester) async {
      repository.albums = const [
        GalleryAlbum(
          id: 'aggregate',
          name: 'All native',
          isAll: true,
          assetCount: 10,
        ),
        GalleryAlbum(id: 'camera', name: 'Camera', assetCount: 5),
        GalleryAlbum(id: 'screenshots', name: 'Screenshots', assetCount: 5),
      ];
      await open(tester, initialTab: PhotoSelectionTab.album);
      expect(find.text('All native'), findsNothing);
      expect(find.text('5 photos'), findsNWidgets(2));
      expect(repository.limits, [1, 1]);
      await tester.tap(find.byKey(const ValueKey('album-choice-camera')));
      await tester.pumpAndSettle();
      final selected = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byKey(const ValueKey('album-choice-camera')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(selected.properties.selected, isTrue);
      await apply(tester);
      expect(repository.limits.last, 50);
      expect(repository.filters.last.albumId, 'camera');
      expect(find.text('5 matching photos'), findsOneWidget);
      expect(permissions.requestCalls, 0);
    },
  );

  testWidgets(
    'album and date filters remain combinable across segmented tabs',
    (tester) async {
      await open(tester);
      await select(tester, 'All accessible photos', 'Camera');
      await select(tester, 'All dates', 'Month');
      await apply(tester);
      expect(repository.filters.single.albumId, 'camera');
      expect(repository.filters.single.startInclusive, isNotNull);
      expect(repository.filters.single.endExclusive, isNotNull);
      final all = find.descendant(
        of: find.byType(SegmentedButton<PhotoSelectionTab>),
        matching: find.text('All'),
      );
      await tester.ensureVisible(all);
      await tester.tap(all);
      await tester.pumpAndSettle();
      await apply(tester);
      expect(repository.filters.last.albumId, isNull);
      expect(repository.filters.last.startInclusive, isNull);
      expect(repository.filters.last.endExclusive, isNull);
    },
  );

  testWidgets(
    'explicit all photos; draft does not query before apply; back cancels',
    (tester) async {
      await open(tester);
      expect(find.text('All accessible photos'), findsOneWidget);
      expect(repository.pageCalls, 0);
      await select(tester, 'All accessible photos', 'Camera');
      expect(repository.pageCalls, 0);
      await tester.tap(find.byTooltip('Back'));
      expect(backCalls, 1);
      expect(permissions.requestCalls, 0);
    },
  );

  testWidgets('album selection filters results and starts from null cursor', (
    tester,
  ) async {
    await open(tester);
    await select(tester, 'All accessible photos', 'Camera');
    await apply(tester);
    expect(find.text('5 matching photos'), findsOneWidget);
    expect(repository.filters.single.albumId, 'camera');
    expect(repository.cursors.single, isNull);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets(
    'all photos preserve unknown date; empty album is a successful empty result',
    (tester) async {
      repository.albums = const [
        GalleryAlbum(id: 'empty', name: 'Empty album'),
      ];
      await open(tester);
      await apply(tester);
      expect(find.text('10 matching photos'), findsOneWidget);
      await select(tester, 'All accessible photos', 'Empty album');
      expect(find.text('10 matching photos'), findsNothing);
      await apply(tester);
      expect(find.text('No matching photos'), findsOneWidget);
      expect(repository.filters.last.albumId, 'empty');
    },
  );

  testWidgets(
    'month calendar selection is converted to exact local UTC boundaries',
    (tester) async {
      await open(tester);
      await select(tester, 'All dates', 'Month');
      // The default month is intentionally not assumed by this test.
      final january = find.byKey(const ValueKey('month'));
      await tester.ensureVisible(january);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(january);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(
        find.text('January'),
        -150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('January').last);
      await tester.pump(const Duration(milliseconds: 300));
      await apply(tester);
      final filter = repository.filters.single;
      expect(filter.startInclusive, DateTime(DateTime.now().year, 1).toUtc());
      expect(filter.endExclusive, DateTime(DateTime.now().year, 2).toUtc());
      expect(filter.matchesCaptureTime(null), isFalse);
    },
  );

  testWidgets(
    'unselected date range disables apply; picker cancellation keeps draft',
    (tester) async {
      await open(tester);
      await select(tester, 'All dates', 'Date range');
      expect(
        find.text('Choose a start and end date to show photos.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Show photos'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Show photos'));
      await tester.pump();
      expect(repository.pageCalls, 0);
      await tester.ensureVisible(find.text('Choose dates'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Choose dates'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Choose dates'), findsOneWidget);
      expect(repository.pageCalls, 0);
    },
  );

  testWidgets('late old filter page cannot replace the newly selected album', (
    tester,
  ) async {
    final old = Completer<Result<AssetPage>>();
    repository.pages.add(old.future);
    await open(tester);
    await tester.ensureVisible(find.text('Show photos'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Show photos'));
    await tester.pump();
    expect(repository.pageCalls, 1);
    await select(tester, 'All accessible photos', 'Camera');
    await apply(tester);
    expect(find.text('5 matching photos'), findsOneWidget);
    old.complete(Success(AssetPage(items: const [])));
    await tester.pumpAndSettle();
    expect(find.text('5 matching photos'), findsOneWidget);
    expect(find.text('No matching photos'), findsNothing);
    expect(repository.filters.map((filter) => filter.albumId), [
      null,
      'camera',
    ]);
    expect(repository.cursors, [null, null]);
  });

  testWidgets('lost album is explicit and never silently switches to all', (
    tester,
  ) async {
    await open(tester);
    await select(tester, 'All accessible photos', 'Camera');
    await apply(tester);
    repository.albums = const [
      GalleryAlbum(id: 'screenshots', name: 'Screenshots'),
    ];
    repository.changes.add(null);
    await tester.pumpAndSettle();
    expect(
      find.text('This album is no longer accessible. Choose another album.'),
      findsWidgets,
    );
    expect(find.text('5 matching photos'), findsNothing);
    expect(
      repository.filters.every((filter) => filter.albumId == 'camera'),
      isTrue,
    );
  });

  testWidgets(
    'album loading and safe failure can retry without querying photos',
    (tester) async {
      final albums = Completer<Result<List<GalleryAlbum>>>();
      repository.albumReplies.add(albums.future);
      await open(tester, settle: false);
      final semantics = tester.ensureSemantics();

      expect(find.bySemanticsLabel('Loading albums'), findsOneWidget);
      semantics.dispose();
      expect(repository.pageCalls, 0);
      albums.complete(const Failed(Failure.galleryUnavailable));
      await tester.pumpAndSettle();
      expect(
        find.text('Albums could not be loaded. Try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('All accessible photos'), findsOneWidget);
      expect(repository.pageCalls, 0);
    },
  );

  testWidgets(
    'page failure is separate from empty; retry preserves the filter',
    (tester) async {
      repository.pages.add(
        Future.value(const Failed(Failure.galleryUnavailable)),
      );
      await open(tester);
      await select(tester, 'All accessible photos', 'Camera');
      await apply(tester);
      expect(
        find.text('Photos could not be loaded. Try again.'),
        findsOneWidget,
      );
      expect(find.text('No matching photos'), findsNothing);
      await tester.ensureVisible(find.text('Try again'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('5 matching photos'), findsOneWidget);
      expect(
        repository.filters.every((filter) => filter.albumId == 'camera'),
        isTrue,
      );
    },
  );

  testWidgets('revocation hides old results and discards a pending page', (
    tester,
  ) async {
    final old = Completer<Result<AssetPage>>();
    repository.pages.add(old.future);
    await open(tester);
    await tester.ensureVisible(find.text('Show photos'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Show photos'));
    await tester.pump();
    permissions.access = accessFor(PermissionState.denied);
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    old.complete(Success(AssetPage(items: const [])));
    await tester.pumpAndSettle();
    expect(
      find.text('Photo access changed. Allow access to continue.'),
      findsOneWidget,
    );
    expect(find.text('No matching photos'), findsNothing);
    expect(find.text('Show photos'), findsNothing);
    expect(permissions.requestCalls, 0);
  });

  testWidgets(
    'limited permission is explained; equal-enum refresh resets old preview',
    (tester) async {
      permissions.access = accessFor(PermissionState.limited);
      await open(tester);
      expect(
        find.text('Only the photos you selected are available.'),
        findsOneWidget,
      );
      await apply(tester);
      expect(find.text('10 matching photos'), findsOneWidget);
      await container.read(galleryPermissionProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(find.text('10 matching photos'), findsNothing);
      expect(permissions.requestCalls, 0);
    },
  );

  testWidgets('calendar input returns inclusive days as UTC half-open filter', (
    tester,
  ) async {
    await open(tester);
    await select(tester, 'All dates', 'Date range');
    await tester.ensureVisible(find.text('Choose dates'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Choose dates'));
    await tester.pumpAndSettle();
    final material = MaterialLocalizations.of(
      tester.element(find.byType(DateRangePickerDialog)),
    );
    await tester.tap(find.byTooltip(material.inputDateModeButtonLabel));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '01/07/2026');
    await tester.enterText(find.byType(TextField).at(1), '01/07/2026');
    await tester.tap(find.text(material.okButtonLabel));
    await tester.pumpAndSettle();
    await apply(tester);
    expect(
      repository.filters.single.startInclusive,
      DateTime(2026, 1, 7).toUtc(),
    );
    expect(
      repository.filters.single.endExclusive,
      DateTime(2026, 1, 8).toUtc(),
    );
  });

  testWidgets('a date picker reply after permission revocation is ignored', (
    tester,
  ) async {
    await open(tester);
    await select(tester, 'All dates', 'Date range');
    await tester.ensureVisible(find.text('Choose dates'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Choose dates'));
    await tester.pumpAndSettle();
    permissions.access = accessFor(PermissionState.denied);
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(DateRangePickerDialog))).pop(
      DateTimeRange(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 2)),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Photo access changed. Allow access to continue.'),
      findsOneWidget,
    );
    expect(repository.pageCalls, 0);
    expect(tester.takeException(), isNull);
  });
  for (final locale in ['en', 'tr']) {
    for (final dark in [false, true]) {
      testWidgets('small screen 2x text locale=$locale dark=$dark', (
        tester,
      ) async {
        tester.view.reset();
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await open(tester, locale: locale, dark: dark, scale: 2);
        await select(
          tester,
          locale == 'en' ? 'All dates' : 'Tüm tarihler',
          locale == 'en' ? 'Month' : 'Ay',
        );
        final button = find.text(
          locale == 'en' ? 'Show photos' : 'Fotoğrafları göster',
        );
        await tester.ensureVisible(button);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
