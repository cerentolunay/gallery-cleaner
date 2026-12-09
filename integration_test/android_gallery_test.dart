import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/data/device_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';

import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/gallery/presentation/gallery_repository_probe_screen.dart';

T value<T>(Result<T> result) {
  if (result is! Success<T>) throw StateError('Gallery operation unavailable');
  return result.value;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<({ProviderContainer container, GalleryFilter filter})> prepare(
    WidgetTester tester,
  ) async {
    final container = ProviderContainer();
    final subscription = container.listen(galleryRepositoryProvider, (_, _) {});
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      subscription.close();
      container.dispose();
    });
    await container.read(galleryPermissionProvider.notifier).refresh();
    expect(
      container.read(galleryPermissionProvider).canRead,
      isTrue,
      reason:
          'Grant photo access before running these device-only fixture tests',
    );
    if (const bool.fromEnvironment('EXPECT_LIMITED')) {
      expect(
        container.read(galleryPermissionProvider).permission,
        PermissionState.limited,
      );
    }
    final repository = container.read(galleryRepositoryProvider);
    expect(
      defaultTargetPlatform,
      TargetPlatform.android,
      reason: 'Device-test target platform',
    );
    expect(
      (repository as DeviceGalleryRepository).isCurrent(),
      isTrue,
      reason: 'Device-test repository scope must remain active',
    );
    final albums = value(await repository.listAlbums());
    final fixtures = albums
        .where((album) => album.name == 'GalleryCleaner_ENG05_Fixtures')
        .toList();
    expect(
      fixtures.length,
      1,
      reason: 'Prepare the generated fixture album only',
    );
    return (
      container: container,
      filter: GalleryFilter(albumId: fixtures.single.id),
    );
  }

  testWidgets(
    'native fixture metadata, distinct decodable thumbnails and resolve',
    (tester) async {
      await tester.runAsync(() async {
        final setup = await prepare(tester);
        final repository = setup.container.read(galleryRepositoryProvider);
        final page = value(
          await repository.pageAssets(filter: setup.filter, limit: 50),
        );
        expect(page.items.length, 5);
        expect(page.items.map((item) => item.id).toSet().length, 5);
        expect(
          page.items.every((item) => item.width == 256 && item.height == 256),
          isTrue,
        );
        expect(page.items.every((item) => item.bytes == null), isTrue);
        expect(page.items.every((item) => item.isFavorite != null), isTrue);
        final previews = <String>{};
        for (final media in page.items) {
          expect(media.capturedAt?.isUtc, isTrue);
          final resolved = value(await repository.resolve(media.id));
          expect(resolved?.id == media.id, isTrue);
          final bytes = value(await repository.thumbnail(media.id, size: 192));
          expect(bytes?.isNotEmpty, isTrue);
          previews.add(base64Encode(bytes!));
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          expect(frame.image.width > 0 && frame.image.height > 0, isTrue);
          frame.image.dispose();
          codec.dispose();
        }
        expect(
          previews.length,
          5,
          reason: 'Each generated photo has a distinct preview',
        );
      });
    },
    skip: !Platform.isAndroid,
  );

  testWidgets(
    'native cursor and empty fixture filter follow the same port',
    (tester) async {
      await tester.runAsync(() async {
        final setup = await prepare(tester);
        final repository = setup.container.read(galleryRepositoryProvider);
        final first = value(
          await repository.pageAssets(filter: setup.filter, limit: 2),
        );
        final second = value(
          await repository.pageAssets(
            filter: setup.filter,
            cursor: first.nextCursor,
            limit: 2,
          ),
        );
        final third = value(
          await repository.pageAssets(
            filter: setup.filter,
            cursor: second.nextCursor,
            limit: 2,
          ),
        );
        expect(first.items.length, 2);
        expect(second.items.length, 2);
        expect(third.items.length, 1);
        expect(
          [
            ...first.items,
            ...second.items,
            ...third.items,
          ].map((item) => item.id).toSet().length,
          5,
        );
        expect(third.nextCursor, isNull);
        final empty = value(
          await repository.pageAssets(
            filter: GalleryFilter(
              albumId: setup.filter.albumId,
              startInclusive: DateTime.utc(2100),
              endExclusive: DateTime.utc(2101),
            ),
            limit: 50,
          ),
        );
        expect(empty.items, isEmpty);
      });
    },
    skip: !Platform.isAndroid,
  );

  testWidgets(
    'expired application permission revision rejects native reader',
    (tester) async {
      await tester.runAsync(() async {
        final setup = await prepare(tester);
        final old = setup.container.read(galleryRepositoryProvider);
        setup.container.read(galleryPermissionProvider.notifier).suspend();
        expect(
          await old.pageAssets(filter: setup.filter, limit: 5),
          isA<Failed<AssetPage>>(),
        );
        await setup.container.read(galleryPermissionProvider.notifier).resume();
        expect(
          value(
            await setup.container
                .read(galleryRepositoryProvider)
                .pageAssets(filter: setup.filter, limit: 5),
          ).items.length,
          5,
        );
        expect(
          await old.pageAssets(filter: setup.filter, limit: 5),
          isA<Failed<AssetPage>>(),
        );
      });
    },
    skip: !Platform.isAndroid,
  );

  testWidgets(
    'real fixture probe displays five photos through providers',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: GalleryRepositoryProbeScreen()),
        ),
      );
      for (
        var frame = 0;
        frame < 150 &&
            (find.text('Photo 5').evaluate().isEmpty ||
                find.byType(Image).evaluate().length != 5);
        frame++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(find.text('Photo 1'), findsOneWidget);
      expect(find.text('Photo 5'), findsOneWidget);
      expect(find.byType(Image), findsNWidgets(5));
      expect(tester.takeException(), isNull);
    },
    skip: !Platform.isAndroid,
  );
}
