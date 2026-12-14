import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../test/features/cleaning/trash_execution_screen_test.dart' as screens;
import '../test/features/cleaning/trash_confirmation_interaction_test.dart'
    as interaction;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const channels = [
    MethodChannel('com.fluttercandies/photo_manager'),
    MethodChannel('app.gallery/platform.v1'),
    MethodChannel('gallery_cleaner/eng19_fixtures.v1'),
    MethodChannel('gallery_cleaner/eng21_fixtures.v1'),
    MethodChannel('gallery_cleaner/eng06_trash.v1'),
  ];
  final messenger = binding.defaultBinaryMessenger;
  var unexpectedNativeCalls = 0;
  var totalBoundaryCalls = 0;
  setUp(() {
    unexpectedNativeCalls = 0;
    for (final channel in channels) {
      messenger.setMockMethodCallHandler(channel, (_) async {
        unexpectedNativeCalls++;
        totalBoundaryCalls++;
        throw StateError('Synthetic UI test crossed a native media boundary');
      });
    }
  });
  tearDown(() {
    for (final channel in channels) {
      messenger.setMockMethodCallHandler(channel, null);
    }
    expect(unexpectedNativeCalls, 0);
  });
  tearDownAll(() {
    binding.reportData = {
      'eng21ui': {
        'syntheticOnly': true,
        'nativeBoundaryCalls': totalBoundaryCalls,
        'widgetResults': binding.results.length,
        'widgetFailures': binding.failureMethodsDetails.length,
      },
    };
  });
  screens.main();
  interaction.main();
}
