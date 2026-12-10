import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/gallery/data/fake_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';

import '../features/gallery/support/fake_gallery_permission_gateway.dart';

void main() {
  testWidgets('default session composition keeps welcome and home DB-free', (
    tester,
  ) async {
    var productOpens = 0;
    var stagingOpens = 0;
    final permission = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    final container = ProviderContainer(
      overrides: [
        databaseExecutorFactoryProvider.overrideWithValue(() {
          productOpens++;
          throw StateError('Startup must not open the product database');
        }),
        snapshotExecutorFactoryProvider.overrideWithValue(() {
          stagingOpens++;
          throw StateError('Startup must not open snapshot staging');
        }),
        galleryPermissionGatewayProvider.overrideWithValue(permission),
        galleryRepositoryProvider.overrideWithValue(FakeGalleryRepository()),
      ],
    );
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);

    try {
      // Keep the production lifecycle, navigation and controller providers.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const GalleryCleanerApp(locale: Locale('en')),
        ),
      );
      await tester.pumpAndSettle();

      expect(container.read(appRouterProvider).state.uri.path, '/welcome');
      expect(find.text('Review your photos'), findsOneWidget);
      expect(productOpens, 0);
      expect(stagingOpens, 0);

      final next = find.text('Continue');
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();

      expect(container.read(appRouterProvider).state.uri.path, '/home');
      expect(find.text('Gallery cleanup'), findsOneWidget);
      expect(find.text('New session'), findsOneWidget);
      expect(productOpens, 0);
      expect(stagingOpens, 0);
      expect(permission.requestCalls, 0);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      container.dispose();
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    }
  });
}
