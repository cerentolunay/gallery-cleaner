import 'package:integration_test/integration_test_driver.dart';

Future<void> main() async {
  await integrationDriver(
    timeout: const Duration(minutes: 2),
    responseDataCallback: (data) => writeResponseData(
      data,
      destinationDirectory: 'build',
      testOutputFilename: 'eng13-device-response',
    ),
  );
}
