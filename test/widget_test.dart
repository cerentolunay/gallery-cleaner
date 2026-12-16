import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/navigation/launch_state_source.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

import 'app/support/navigation_harness.dart';
import 'features/gallery/support/fake_gallery_permission_gateway.dart';

void main() {
  testWidgets('app shell starts with welcome and no fabricated gallery count', (
    tester,
  ) async {
    final h = NavigationHarness();
    h.launch.snapshot = const LaunchSnapshot(welcomeCompleted: false);
    await h.open(tester);
    expect(
      find.text('Organize your photos. Make room for more.'),
      findsOneWidget,
    );
    expect(find.textContaining('Sample photos:'), findsNothing);
    expect(h.permissions.requestCalls, 0);
  });

  testWidgets('normal startup uses the real permission state port', (
    tester,
  ) async {
    final h = NavigationHarness();
    await h.open(tester);
    expect(find.text('Your photo archive, ready.'), findsOneWidget);
    expect(h.permissions.checkCalls, greaterThan(0));
  });

  testWidgets('denied access opens the permission surface', (tester) async {
    final h = NavigationHarness();
    h.permissions.access = accessFor(PermissionState.denied);
    await h.open(tester);
    expect(find.text('Access to your photos'), findsOneWidget);
    expect(h.permissions.requestCalls, 0);
  });
}
