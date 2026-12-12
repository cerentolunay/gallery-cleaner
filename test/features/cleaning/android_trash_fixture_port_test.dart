import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/data/android_trash_fixture_port.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('gallery_cleaner/eng19_fixtures.v1');
  const port = AndroidTrashFixturePort();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Map<String, Object?> catalog;
  final calls = <MethodCall>[];
  setUp(() {
    calls.clear();
    catalog = {
      'refs': List.generate(
        100,
        (i) => <String, Object?>{
          'platform': 'android',
          'nativeId': '${i + 1}',
          'volume': 'external_primary',
        },
      ),
      'operationId': 'fixture-existing',
    };
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'armRecreation' ? null : catalog;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));
  test('recovery load never prepares or validates live media', () async {
    final value = await port.load(prepare: false);
    expect(value!.ids, hasLength(100));
    expect(value.operationId, 'fixture-existing');
    expect(calls.map((call) => call.method), ['catalog']);
  });
  test(
    'validation and recreation arming are separate explicit operations',
    () async {
      await port.validate();
      await port.armRecreation('fixture-existing');
      expect(calls.map((call) => call.method), ['validate', 'armRecreation']);
      expect(calls.last.arguments, {'operationId': 'fixture-existing'});
    },
  );
  test(
    'foreign or duplicate refs and invalid operations fail closed',
    () async {
      final refs = catalog['refs']! as List<Map<String, Object?>>;
      final original = Map<String, Object?>.from(refs[0]);
      for (final replacement in [
        {...original, 'platform': 'ios'},
        {...original, 'volume': 'external'},
        {...original, 'nativeId': '2'},
      ]) {
        refs[0] = replacement;
        await expectLater(port.load(prepare: false), throwsStateError);
      }
      refs[0] = original;
      catalog['operationId'] = '../invalid';
      await expectLater(port.validate(), throwsStateError);
    },
  );
}
