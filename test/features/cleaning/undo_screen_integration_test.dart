import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/decision_fixture.dart';
import 'support/decision_screen_scenario.dart';
import 'support/swipe_fixture.dart';

void main() {
  late Uint8List image;
  setUpAll(() async => image = await swipeFixture(Colors.purple));
  for (final language in ['tr', 'en']) {
    testWidgets(
      '$language real SQLite review undo restores photo and supports repeated undo',
      (tester) async {
        final fixture = DecisionFixture();
        try {
          await runDecisionScreenScenario(
            tester,
            fixture,
            image,
            language: language,
            verifyUndo: true,
          );
        } finally {
          await tester.runAsync(fixture.close);
        }
      },
    );
  }
}
