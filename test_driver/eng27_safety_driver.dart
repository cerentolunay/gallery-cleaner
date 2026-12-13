import 'package:integration_test/integration_test_driver.dart';

import 'eng27_result_contract.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 10),
  writeResponseOnFailure: true,
  responseDataCallback: (data) async {
    await writeResponseData(
      data,
      destinationDirectory: 'build/eng27/device',
      testOutputFilename:
          'synthetic-response-${DateTime.now().toUtc().millisecondsSinceEpoch}',
    );
    validateEng27Report(data);
  },
);
