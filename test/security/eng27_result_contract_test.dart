import 'package:flutter_test/flutter_test.dart';

import '../../test_driver/eng27_result_contract.dart';

void main() {
  Map<String, dynamic> valid() => {
    'syntheticOnly': true,
    'outerBoundaryCalls': 0,
    'widgetFailures': 0,
    'widgetResults': 5,
  };

  test('all five widget scenarios with no boundary violation are accepted', () {
    expect(() => validateEng27Report({'eng27': valid()}), returnsNormally);
  });

  test('missing or malformed evidence is never a passing device run', () {
    for (final value in [
      null,
      <String, dynamic>{},
      {'eng27': []},
    ]) {
      expect(() => validateEng27Report(value), throwsStateError);
    }
  });

  test('a caught native violation fails even when every widget passed', () {
    final report = valid()..['outerBoundaryCalls'] = 1;
    expect(() => validateEng27Report({'eng27': report}), throwsStateError);
  });

  test('failed or incomplete widget coverage cannot pass', () {
    for (final change in [
      {'widgetFailures': 1},
      {'widgetResults': 4},
      {'widgetResults': 6},
      {'syntheticOnly': false},
    ]) {
      expect(
        () => validateEng27Report({
          'eng27': {...valid(), ...change},
        }),
        throwsStateError,
      );
    }
  });

  test('coerced counts and absent fields fail closed', () {
    for (final key in [
      'outerBoundaryCalls',
      'widgetFailures',
      'widgetResults',
    ]) {
      for (final value in [null, '0', 0.0, false]) {
        expect(
          () => validateEng27Report({
            'eng27': {...valid(), key: value},
          }),
          throwsStateError,
        );
      }
    }
  });
}
