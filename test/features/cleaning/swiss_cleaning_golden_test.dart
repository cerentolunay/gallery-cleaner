import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/review_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/swipe_screen.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';

import 'review_screen_test.dart' as review;
import 'swipe_screen_test.dart' as swipe;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Uint8List scenery;
  setUpAll(() async {
    // Repository-owned synthetic scenery; never reads a device photo library.
    scenery = File('docs/design/high-fidelity/coast.png').readAsBytesSync();
    final fonts = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    await fonts.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  Future<void> phone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('immersive dark swipe photo and three labeled actions', (
    tester,
  ) async {
    await phone(tester);
    final h = swipe.Harness();
    h.gallery.preview = scenery;
    h.gallery.resolved = Success(
      MediaRef(
        id: swipe.photoId,
        width: 1536,
        height: 2048,
        capturedAt: DateTime.utc(2026, 12, 10, 8, 30),
        bytes: 2400000,
        isFavorite: false,
      ),
    );
    await h.open(tester, locale: 'tr', dark: true);
    expect(find.byKey(const ValueKey('swipe-actions')), findsOneWidget);
    expect(h.decisions, isEmpty);
    await expectLater(
      find.byType(SwipeScreen),
      matchesGoldenFile('goldens/swiss_swipe_dark.png'),
    );
  });

  for (final language in ['tr', 'en']) {
    testWidgets(
      '$language candidate review three column grid and explicit confirmation entry',
      (tester) async {
        await phone(tester);
        final h = review.ReviewHarness();
        try {
          await h.open(tester, scenery, language: language, fake: false);
          await tester.runAsync(
            () => precacheImage(
              MemoryImage(scenery),
              tester.element(find.byType(ReviewScreen)),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('review-photo-grid')),
            findsOneWidget,
          );
          expect(h.snapshots, isEmpty);
          expect(
            tester
                .getSize(
                  find.widgetWithText(TextButton, h.l.reviewRemove).first,
                )
                .height,
            greaterThanOrEqualTo(48),
          );
          await expectLater(
            find.byType(ReviewScreen),
            matchesGoldenFile(
              language == 'tr'
                  ? 'goldens/swiss_review_light.png'
                  : 'goldens/swiss_review_light_en.png',
            ),
          );
          expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
        } finally {
          await h.close(tester);
        }
      },
    );

    testWidgets('$language concise trash confirmation with optional details', (
      tester,
    ) async {
      await phone(tester);
      final h = review.ReviewHarness();
      try {
        await h.open(
          tester,
          scenery,
          language: language,
          fake: false,
          trashEnabled: true,
        );
        await h.tap(tester, h.l.reviewPrepare);
        expect(find.text(h.l.reviewConfirmTitle), findsOneWidget);
        expect(find.textContaining(h.l.trashPolicy), findsNothing);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/swiss_confirmation_$language.png'),
        );
        expect(h.snapshots, isEmpty);
        expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
      } finally {
        await h.close(tester);
      }
    });
  }
}
