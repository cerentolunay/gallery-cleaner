import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 3),
  responseDataCallback: (data) async {
    await writeResponseData(
      data,
      testOutputFilename: 'eng16-device-response',
      destinationDirectory: 'build',
    );
  },
);
