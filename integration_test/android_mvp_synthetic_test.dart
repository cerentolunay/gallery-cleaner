import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/app/mvp_flow_test.dart' as flow;

/// Real Android Flutter/SQLite execution with isolated synthetic databases,
/// fake gallery/permission ports and a guarded platform channel. This is not
/// acceptance of Android system consent, MediaStore or process death.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // A stray direct plugin call must not reach a real gallery or native trash,
  // even if application code catches its exception. The flow tests also fence
  // their own gateway channels; this covers the other imported scenarios.
  const channels = [
    MethodChannel('com.fluttercandies/photo_manager'),
    MethodChannel('app.gallery/platform.v1'),
    MethodChannel('gallery_cleaner/eng19_fixtures.v1'),
    MethodChannel('gallery_cleaner/eng06_trash.v1'),
  ];
  final messenger = binding.defaultBinaryMessenger;
  var unexpectedNativeCalls = 0;
  var outerBoundaryCalls = 0;
  setUp(() {
    unexpectedNativeCalls = 0;
    for (final channel in channels) {
      messenger.setMockMethodCallHandler(channel, (_) async {
        unexpectedNativeCalls++;
        outerBoundaryCalls++;
        throw StateError('Synthetic suite crossed a real media boundary');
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
      ...?binding.reportData,
      'eng27': {
        'syntheticOnly': true,
        'outerBoundaryCalls': outerBoundaryCalls,
        'widgetResults': binding.results.length,
        'widgetFailures': binding.failureMethodsDetails.length,
      },
    };
  });
  flow.main();
}
