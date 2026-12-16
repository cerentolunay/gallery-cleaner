import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_thumbnail_provider.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/gallery/presentation/filter_screen.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import 'package:gallery_cleaner/shared/widgets/gallery_components.dart';

import '../cleaning/support/swipe_fixture.dart';
import 'paged_gallery_controller_test.dart' show GeneratedRepository, photo;
import 'support/fake_gallery_permission_gateway.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;
  late GeneratedRepository repository;
  late FakeGalleryPermissionGateway permissions;
  late ProviderContainer container;
  setUp(() {
    repository = GeneratedRepository(100);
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
    Locale locale = const Locale('en'),
    double textScale = 1,
    bool dark = false,
  }) async {
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: dark ? GalleryTheme.dark : GalleryTheme.light,
          locale: locale,
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          ),
          home: FilterScreen(onBack: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final show = find.text(
      locale.languageCode == 'tr' ? 'Fotoğrafları göster' : 'Show photos',
    );
    await tester.ensureVisible(show);
    await tester.pump();
    await tester.tap(show);
    await tester.pumpAndSettle();
  }

  Future<void> reach(
    WidgetTester tester,
    Finder target, {
    double step = 1000,
  }) async {
    for (var attempt = 0; attempt < 80; attempt++) {
      await tester.pumpAndSettle();
      if (target.hitTestable().evaluate().isNotEmpty) return;
      await tester.drag(find.byType(CustomScrollView), Offset(0, -step));
    }
    expect(target.hitTestable(), findsOneWidget);
  }

  Future<void> reachAction(WidgetTester tester, String label) =>
      reach(tester, find.text(label));

  Future<void> bottom(WidgetTester tester) =>
      reachAction(tester, 'Load more photos');

  testWidgets(
    'five square thumbnails per row with a left-aligned partial row',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      repository.count = 7;
      final previewBytes = await tester.runAsync(
        () => swipeFixture(Colors.orange),
      );
      repository.thumbnails.addAll([
        for (var i = 0; i < repository.count; i++)
          Future.value(Success(previewBytes)),
      ]);
      await open(tester);
      Finder tile(int index) => find.byKey(ValueKey(photo(index).id));
      await tester.scrollUntilVisible(tile(6), 120);
      await tester.pumpAndSettle();
      final first = tester.getRect(tile(0));
      final sixth = tester.getRect(tile(5));
      expect(first.width, closeTo(first.height, .01));
      expect(first.height, lessThan(90));
      for (var i = 1; i < 5; i++) {
        final rect = tester.getRect(tile(i));
        expect(rect.top, closeTo(first.top, .01));
        expect(rect.left, greaterThan(tester.getRect(tile(i - 1)).right));
      }
      expect(sixth.top, greaterThan(first.bottom));
      expect(sixth.left, closeTo(first.left, .01));
      expect(
        tester.getRect(tile(6)).left,
        closeTo(tester.getRect(tile(1)).left, .01),
      );
      final preview = tester.widget<Image>(
        find.descendant(of: tile(0), matching: find.byType(Image)),
      );
      expect(preview.fit, BoxFit.cover);
      expect(find.bySemanticsLabel('Photo 7'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('footer reads the next cursor and keeps failures retryable', (
    tester,
  ) async {
    await open(tester);
    await bottom(tester);
    repository.pages.add(
      Future.value(const Failed(Failure.galleryUnavailable)),
    );
    await tester.tap(find.text('Load more photos'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'More photos could not be loaded. Try again or reload the results.',
      ),
      findsOneWidget,
    );
    expect(repository.pageCalls, 2);
    await reachAction(tester, 'Try again');
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repository.pageCalls, 3);
    expect(repository.requested.last, photo(49).id);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'visible thumbnail rows stay bounded; permission clears previews',
    (tester) async {
      await open(tester);
      await tester.scrollUntilVisible(
        find.bySemanticsLabel('Photo 1'),
        150,
        maxScrolls: 20,
      );
      await tester.pumpAndSettle();
      expect(repository.thumbnailCalls, lessThan(30));
      final loader = container.read(thumbnailLoaderProvider);
      permissions.access = accessFor(PermissionState.denied);
      await container.read(galleryPermissionProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Photo 1'), findsNothing);
      expect(loader.cachedEntries, 0);
      expect(loader.pendingCount, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('late append cannot repopulate a new filter', (tester) async {
    await open(tester);
    await bottom(tester);
    final response = Completer<Result<AssetPage>>();
    repository.pages.add(response.future);
    await tester.tap(find.text('Load more photos'));
    await tester.pump();
    permissions.access = accessFor(PermissionState.denied);
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    response.complete(Success(AssetPage(items: [photo(50)])));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Photo 51'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fourth page starts at its first photo after window eviction', (
    tester,
  ) async {
    repository.count = 250;
    await open(tester);
    for (final first in [51, 101, 151]) {
      await bottom(tester);
      await tester.tap(find.text('Load more photos'));
      await tester.pumpAndSettle();
      final label = find.bySemanticsLabel('Photo $first');
      expect(label.hitTestable(), findsOneWidget);
    }
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 350));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Photo 150'), findsOneWidget);
    await bottom(tester);
    expect(find.bySemanticsLabel('Photo 200'), findsOneWidget);
    await reachAction(tester, 'Reload from the beginning');
    final loadMore = tester.getRect(
      find.widgetWithText(FilledButton, 'Load more photos'),
    );
    final reload = tester.getRect(
      find.widgetWithText(OutlinedButton, 'Reload from the beginning'),
    );
    expect(reload.top - loadMore.bottom, greaterThanOrEqualTo(8));
    await tester.tap(find.text('Reload from the beginning'));
    await tester.pumpAndSettle();
    await reach(tester, find.bySemanticsLabel('Photo 1'), step: 100);
    expect(find.bySemanticsLabel('Photo 1').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('Photo 151'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'library restart clears an anchor still present in the new page',
    (tester) async {
      await open(tester);
      await bottom(tester);
      await tester.tap(find.text('Load more photos'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Photo 51').hitTestable(), findsOneWidget);
      repository.pages.add(
        Future.value(
          Success(
            AssetPage(
              items: [for (var i = 40; i < 90; i++) photo(i)],
              nextCursor: photo(89).id,
            ),
          ),
        ),
      );
      repository.changes.add(null);
      await tester.pumpAndSettle();
      expect(find.text('Show photos').hitTestable(), findsOneWidget);
      await reach(tester, find.bySemanticsLabel('Photo 1'), step: 100);
      expect(find.bySemanticsLabel('Photo 1').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('TR page error remains actionable at 320px and 200% text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final semantics = tester.ensureSemantics();
    try {
      await open(tester, locale: const Locale('tr'), textScale: 2, dark: true);
      final more = find.text('Daha fazla fotoğraf yükle');
      await reachAction(tester, 'Daha fazla fotoğraf yükle');
      repository.pages.add(
        Future.value(const Failed(Failure.galleryUnavailable)),
      );
      await tester.tap(more);
      await tester.pumpAndSettle();
      final retry = find.text('Tekrar dene');
      await reachAction(tester, 'Tekrar dene');
      final action = find.widgetWithText(GalleryAction, 'Tekrar dene');
      expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
      final button = find.widgetWithText(FilledButton, 'Tekrar dene');
      expect(
        tester.getSemantics(button),
        matchesSemantics(
          label: 'Tekrar dene',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(repository.pageCalls, 3);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });
}
