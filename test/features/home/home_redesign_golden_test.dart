import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/home/presentation/home_screen.dart';

import 'home_screen_test.dart' show HomeHarness;

void main() {
  setUpAll(() async {
    final font = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final dark in [false, true]) {
    testWidgets('Home Everyday Blue ${dark ? 'dark' : 'light'}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final home = HomeHarness()
        ..albums = const [
          GalleryAlbum(
            id: 'all-fixtures',
            name: 'All',
            assetCount: 10,
            isAll: true,
          ),
          GalleryAlbum(id: 'camera', name: 'Camera', assetCount: 5),
        ];
      await home.open(
        tester,
        locale: 'tr',
        dark: dark,
        hasBottomNavigation: true,
      );
      await expectLater(
        find.byType(HomeScreen),
        matchesGoldenFile('goldens/home-${dark ? 'dark' : 'light'}.png'),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
