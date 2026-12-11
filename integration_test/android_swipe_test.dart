import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/photo_card.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import '../test/features/cleaning/support/swipe_fixture.dart';
import 'android_home_test.dart' as home;
import 'android_filter_test.dart' as fixtures;

void main() {
  home.main(); // Two real gallery/disk SQLite/SWP/Home fixture-route cases.
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'three distinct generated cards accept successive left swipes; protected candidate stays closed',
    (tester) async {
      final images = [
        await swipeFixture(Colors.red),
        await swipeFixture(Colors.green),
        await swipeFixture(Colors.blue),
      ];
      final choices = <SwipeDecision>[];
      var index = 0;
      var protected = false;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          theme: GalleryTheme.light,
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 608),
                child: SingleChildScrollView(
                  child: StatefulBuilder(
                    builder: (context, setState) {
                      update = setState;
                      return Column(
                        children: [
                          Text('Generated gesture fixtures: $index / 3'),
                          PhotoCard(
                            identity: (index, protected),
                            bytes: images[index % 3],
                            candidateAllowed: !protected,
                            onRetry: () {},
                            onDecision: (decision) async {
                              choices.add(decision);
                              update(() => index++);
                              return true;
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await fixtures.settle(tester);
      final gesture = find.byKey(const ValueKey('swipe-gesture'));
      final width = tester.getSize(gesture).width;
      for (var attempt = 0; attempt < 3; attempt++) {
        await fixtures.reveal(tester, gesture);
        await tester.timedDrag(
          gesture,
          Offset(-width * .6, 0),
          const Duration(milliseconds: 700),
        );
        await fixtures.settle(tester);
      }
      expect(choices, List.filled(3, SwipeDecision.candidate));
      update(() => protected = true);
      await fixtures.settle(tester);
      await fixtures.reveal(tester, gesture);
      await tester.timedDrag(
        gesture,
        Offset(-width * .6, 0),
        const Duration(milliseconds: 700),
      );
      await fixtures.settle(tester);
      expect(choices.length, 3);
      await fixtures.reveal(tester, find.text('Keep'));
      await tester.tap(find.text('Keep'));
      await fixtures.settle(tester);
      expect(choices.last, SwipeDecision.keep);
      expect(tester.takeException(), isNull);
      binding.reportData = {
        ...?binding.reportData,
        'swipeFixture': {
          'successiveCandidates': 3,
          'protectedCandidateBlocked': true,
          'keepAvailable': true,
          'nativeTrashRequested': false,
        },
      };
    },
    skip: !Platform.isAndroid,
  );
}
