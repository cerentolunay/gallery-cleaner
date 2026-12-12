import 'package:integration_test/integration_test.dart';

import '../test/app/mvp_flow_test.dart' as flow;
import '../test/app/preferences_app_test.dart' as preferences;

/// Real Android Flutter/SQLite execution with isolated synthetic databases,
/// fake gallery/permission ports and a guarded platform channel. This is not
/// acceptance of Android system consent, MediaStore or process death.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  flow.main();
  preferences.main();
}
