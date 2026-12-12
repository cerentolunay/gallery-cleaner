import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import '../test/features/cleaning/support/decision_fixture.dart';
import '../test/features/cleaning/support/decision_screen_scenario.dart';
import '../test/features/cleaning/support/swipe_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late Uint8List image;
  setUpAll(() async => image = await swipeFixture(Colors.purple));
  testWidgets(
    'synthetic file SQLite decisions: rollback, retry, gesture, reopen',
    (tester) async {
      final parent = await getTemporaryDirectory();
      final directory = await parent.createTemp('eng16-fixture-');
      final file = File('${directory.path}/fixture.sqlite');
      var fixture = DecisionFixture(executor: NativeDatabase(file));
      try {
        await runDecisionScreenScenario(tester, fixture, image);
        await fixture.close();
        fixture = DecisionFixture(executor: NativeDatabase(file));
        final position = await fixture.position();
        expect(position.session.revision, 3);
        expect(position.session.cursor, isNull);
        expect(await fixture.count('decision_event'), 3);
        binding.reportData = {
          'syntheticOnly': true,
          'fileSqlite': true,
          'rollback': true,
          'explicitSameCommandRetry': true,
          'gestureAndButton': true,
          'committedDecisions': 3,
          'reopened': true,
          'nativeTrashCalls': 0,
          'galleryPermissionRequests': 0,
          'privateProductDatabaseUsed': false,
        };
      } finally {
        await fixture.close();
        if (!directory.absolute.path.startsWith(
          '${parent.absolute.path}${Platform.pathSeparator}',
        )) {
          throw StateError('Fixture cleanup outside its cache parent refused');
        }
        await directory.delete(recursive: true);
      }
    },
    skip: !Platform.isAndroid,
  );
}
