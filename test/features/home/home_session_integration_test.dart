import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/navigation/launch_controller.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/features/cleaning/application/recent_session.dart';
import 'package:gallery_cleaner/features/cleaning/application/session_preparation.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_albums_provider.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';

import '../../app/support/navigation_harness.dart';
import '../cleaning/support/session_test_gallery.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';

Future<void> waitForUi(WidgetTester tester, bool Function() ready) async {
  for (var attempt = 0; attempt < 250; attempt++) {
    await tester.pump();
    if (ready()) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  }
  fail('The persisted navigation did not settle');
}

void main() {
  testWidgets(
    'real snapshot creation, route pause, Home card and resume share the same DB session',
    (tester) async {
      final gallery = SessionTestGallery(count: 3, enablePhotoReads: true);
      final permission = FakeGalleryPermissionGateway()
        ..access = accessFor(PermissionState.authorized);
      final container = ProviderContainer(
        overrides: [
          launchStateSourceProvider.overrideWithValue(FakeLaunchSource()),
          databaseExecutorFactoryProvider.overrideWithValue(
            NativeDatabase.memory,
          ),
          snapshotExecutorFactoryProvider.overrideWithValue(
            NativeDatabase.memory,
          ),
          galleryRepositoryProvider.overrideWithValue(gallery),
          // This snapshot fixture intentionally forbids album enumeration.
          galleryAlbumsProvider.overrideWith((ref) async => const []),
          galleryPermissionGatewayProvider.overrideWithValue(permission),
          initialAppLocationProvider.overrideWithValue('/home'),
        ],
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: true);
      final preparation = container.listen(
        sessionPreparationProvider,
        (_, _) {},
      );
      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const GalleryCleanerApp(locale: Locale('en')),
          ),
        );
        await tester.pumpAndSettle();
        // Keep all production controllers, session repository, lifecycle and Home
        // lookup. Only device metadata and SQLite file locations are test seams.
        final created = await tester.runAsync(
          () => container
              .read(sessionPreparationProvider.notifier)
              .start(GalleryFilter()),
        );
        expect(created, isNotNull);
        expect(container.read(recentSessionProvider)?.id, created!.id);
        final router = container.read(appRouterProvider);
        router.go('/session/${created.id}');
        await tester.pumpAndSettle();
        await waitForUi(
          tester,
          () =>
              router.state.uri.path.startsWith('/session/') &&
              find.byTooltip('Return to home').evaluate().isNotEmpty,
        );
        await tester.tap(find.byTooltip('Return to home'));
        await tester.pumpAndSettle();
        await waitForUi(
          tester,
          () =>
              router.state.uri.path == '/home' &&
              find.text('Paused session').evaluate().isNotEmpty,
        );
        expect(router.state.uri.path, '/home');
        expect(find.text('Paused session'), findsOneWidget);
        expect(
          find.textContaining('3 photos in this session\nPhoto 1 of 3'),
          findsOneWidget,
        );
        final persisted = await tester.runAsync(
          () => container.read(sessionControllerProvider).load(created.id),
        );
        expect(persisted, isNotNull);
        await tester.tap(find.text('Continue session'));
        await tester.pumpAndSettle();
        await waitForUi(
          tester,
          () => router.state.uri.path == '/session/${created.id}',
        );
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/session/${created.id}');
        expect(container.read(recentSessionProvider)?.id, created.id);
        expect(permission.requestCalls, 0);
        expect(gallery.forbiddenCalls, 0);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        preparation.close();
        container.dispose();
        await gallery.changes.close();
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      }
    },
  );
}
