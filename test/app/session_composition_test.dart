import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_recovery_providers.dart';
import 'package:gallery_cleaner/features/gallery/data/fake_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';

import '../features/gallery/support/fake_gallery_permission_gateway.dart';

void main() {
  testWidgets(
    'startup scans the recovery journal without starting a session or native operation',
    (tester) async {
      var productOpens = 0;
      var stagingOpens = 0;
      var nativeCalls = 0;
      const trashChannel = MethodChannel('app.gallery/platform.v1');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        trashChannel,
        (call) async {
          nativeCalls++;
          throw StateError('An empty recovery journal must not call native');
        },
      );
      final permission = FakeGalleryPermissionGateway()
        ..access = accessFor(PermissionState.authorized);
      final container = ProviderContainer(
        overrides: [
          databaseExecutorFactoryProvider.overrideWithValue(() {
            productOpens++;
            return NativeDatabase.memory();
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
        // Keep production lifecycle/recovery/navigation/controller composition.
        // Only the connection is replaced by an isolated synthetic database.
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const GalleryCleanerApp(locale: Locale('en')),
          ),
        );
        await tester.pumpAndSettle();

        expect(container.read(appRouterProvider).state.uri.path, '/welcome');
        expect(
          find.text('Organize your photos. Make room for more.'),
          findsOneWidget,
        );
        expect(productOpens, 1);
        expect(stagingOpens, 0);
        final recovery = container.read(trashRecoveryControllerProvider);
        expect(recovery.checked, isTrue);
        expect(recovery.busy, isFalse);
        expect(recovery.blocked, isFalse);
        expect(recovery.failure, isNull);
        expect(recovery.report?.pending, 0);
        expect(nativeCalls, 0);

        final next = find.text('Skip');
        await tester.ensureVisible(next);
        await tester.tap(next);
        await tester.pumpAndSettle();

        expect(container.read(appRouterProvider).state.uri.path, '/home');
        expect(find.text('Your photo archive, ready.'), findsOneWidget);
        expect(find.text('Start cleaning'), findsOneWidget);
        expect(productOpens, 1);
        expect(stagingOpens, 0);
        final database = container.read(appDatabaseProvider);
        expect(await database.select(database.cleaningSessions).get(), isEmpty);
        expect(await database.select(database.trashOperations).get(), isEmpty);
        expect(await database.select(database.decisionEvents).get(), isEmpty);
        expect(nativeCalls, 0);
        expect(permission.requestCalls, 0);
        expect(permission.manageCalls, 0);
        expect(permission.settingsCalls, 0);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        container.dispose();
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          trashChannel,
          null,
        );
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      }
    },
  );
}
