import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_albums_provider.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/gallery/presentation/filter_screen.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import 'support/controlled_gallery_repository.dart';
import 'support/fake_gallery_permission_gateway.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('Inter')
          ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final dark in [false, true]) {
    testWidgets('Album selection Everyday Blue ${dark ? 'dark' : 'light'}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      // Existing licensed local design sample, injected as fixture thumbnails.
      final fixture = (await rootBundle.load(
        'docs/design/high-fidelity/coast.png',
      )).buffer.asUint8List();
      final gallery = ControlledGalleryRepository()
        ..thumbnails.addAll([
          Future.value(Success(fixture)),
          Future.value(Success(fixture)),
        ]);
      final permissions = FakeGalleryPermissionGateway()
        ..access = accessFor(PermissionState.authorized);
      final container = ProviderContainer(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(gallery),
          galleryPermissionGatewayProvider.overrideWithValue(permissions),
          galleryAlbumsProvider.overrideWith(
            (ref) async => const [
              GalleryAlbum(id: 'camera', name: 'Kamera', assetCount: 5),
              GalleryAlbum(
                id: 'screenshots',
                name: 'Ekran görüntüleri',
                assetCount: 5,
              ),
            ],
          ),
        ],
      );
      addTearDown(container.dispose);
      addTearDown(gallery.changes.close);
      await container.read(galleryPermissionProvider.notifier).refresh();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('tr'),
            theme: dark ? GalleryTheme.dark : GalleryTheme.light,
            localizationsDelegates: GalleryLocalizations.localizationsDelegates,
            supportedLocales: GalleryLocalizations.supportedLocales,
            home: FilterScreen(
              onBack: () {},
              initialTab: PhotoSelectionTab.album,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => precacheImage(
          MemoryImage(fixture),
          tester.element(find.byType(FilterScreen)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('album-choice-camera')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(FilterScreen),
        matchesGoldenFile(
          'goldens/filter-album-${dark ? 'dark' : 'light'}.png',
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
