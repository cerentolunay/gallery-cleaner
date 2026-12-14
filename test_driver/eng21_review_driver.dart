import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 10),
  writeResponseOnFailure: true,
  responseDataCallback: (data) async {
    await writeResponseData(
      data,
      destinationDirectory: 'build/eng21/ui-device',
      testOutputFilename:
          'response-${DateTime.now().toUtc().millisecondsSinceEpoch}',
    );
    final report = data?['eng21ui'];
    if (report is! Map ||
        report['syntheticOnly'] != true ||
        report['nativeBoundaryCalls'] != 0 ||
        report['widgetResults'] != 13 ||
        report['widgetFailures'] != 0) {
      throw StateError('ENG-21 UI device evidence is incomplete or failed');
    }
  },
);
