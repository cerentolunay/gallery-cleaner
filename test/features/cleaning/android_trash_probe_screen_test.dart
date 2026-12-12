import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/main_android_trash_bridge_probe.dart' as entry;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const fixtures = MethodChannel('gallery_cleaner/eng19_fixtures.v1');
  const trash = MethodChannel('app.gallery/platform.v1');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final fixtureCalls = <String>[];
  final trashCalls = <String>[];
  final refs = List.generate(
    100,
    (i) => {
      'platform': 'android',
      'nativeId': '${i + 1}',
      'volume': 'external_primary',
    },
  );
  bool existing = true;
  setUp(() {
    fixtureCalls.clear();
    trashCalls.clear();
    existing = true;
    messenger.setMockMethodCallHandler(fixtures, (call) async {
      fixtureCalls.add(call.method);
      if (call.method != 'catalog') {
        throw PlatformException(code: 'fixtureUnavailable');
      }
      return existing
          ? {'refs': refs, 'operationId': 'fixture-existing'}
          : null;
    });
    messenger.setMockMethodCallHandler(trash, (call) async {
      trashCalls.add(call.method);
      expect(call.method, 'reconcile');
      return {
        'version': 1,
        'operationId': 'fixture-existing',
        'items': [
          for (final ref in refs)
            {
              'ref': ref,
              'status': 'unknown',
              'error': 'unknown',
              'verified': false,
            },
        ],
      };
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(fixtures, null);
    messenger.setMockMethodCallHandler(trash, null);
  });
  testWidgets(
    'reopened probe loads pinned refs and offers read-only reconciliation',
    (tester) async {
      entry.main();
      await tester.pumpAndSettle();
      expect(find.text('Pinned fixture count: 100'), findsOneWidget);
      expect(fixtureCalls, ['catalog']);
      expect(trashCalls, isEmpty);
      final review = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Review 100 fixture trash request'),
      );
      expect(review.onPressed, isNull);
      final reconcile = find.text('Reconcile without retry');
      await tester.ensureVisible(reconcile);
      await tester.tap(reconcile);
      await tester.pumpAndSettle();
      expect(trashCalls, ['reconcile']);
      expect(
        find.text('success: 0, cancelled: 0, failed: 0, unknown: 100'),
        findsOneWidget,
      );
      expect(fixtureCalls, ['catalog']);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'no existing catalog never creates fixtures on startup or reload',
    (tester) async {
      existing = false;
      entry.main();
      await tester.pumpAndSettle();
      expect(find.text('Pinned fixture count: 0'), findsOneWidget);
      await tester.tap(find.text('Load existing catalog (read only)'));
      await tester.pumpAndSettle();
      expect(fixtureCalls, ['catalog', 'catalog']);
      expect(trashCalls, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
