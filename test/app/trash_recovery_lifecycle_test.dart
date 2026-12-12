import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gallery_cleaner/app/presentation/app_trash_recovery.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/app/presentation/app_route_screen.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/data/unsupported_trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_recovery_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/cleaning/trash_execution_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_gateway_provider.dart';
import 'package:gallery_cleaner/features/cleaning/trash_recovery_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import '../features/gallery/support/fake_gallery_permission_gateway.dart';

class InventoryOnly implements TrashRecoveryRepository {
  int reads = 0;
  bool unrecognized = false;
  @override
  Future<Result<TrashRecoveryInventory>> inventory() async {
    reads++;
    return Success(
      TrashRecoveryInventory(operationIds: [], unrecognized: unrecognized),
    );
  }

  @override
  Future<Result<TrashRecoveryOperation>> take(
    String operationId, {
    required String lease,
  }) => throw StateError('No operation exists');
  @override
  Future<Result<TrashExecutionReport>> apply(
    TrashRecoveryOperation operation,
    Map<String, TrashResult> results,
  ) => throw StateError('No operation exists');
}

class DoubtController extends SwipeController {
  @override
  SwipeWriteState build() {
    super.build();
    return const SwipeWriteState(trashInDoubt: true);
  }
}

class BlockedRecovery extends TrashRecoveryController {
  @override
  TrashRecoveryState build() =>
      const TrashRecoveryState(checked: true, blocked: true);
}

void main() {
  testWidgets(
    'startup and resume check inventory, live execution lock defers recovery',
    (tester) async {
      final repo = InventoryOnly();
      final container = ProviderContainer(
        overrides: [
          trashRecoveryRepositoryProvider.overrideWithValue(repo),
          trashGatewayProvider.overrideWithValue(
            const UnsupportedTrashGateway(),
          ),
          galleryPermissionGatewayProvider.overrideWithValue(
            FakeGalleryPermissionGateway(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: AppTrashRecovery(child: SizedBox())),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.reads, 2);
      final lock = container.read(trashWorkLockProvider);
      final lease = lock.acquire()!;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(repo.reads, 2);
      lock.release(lease);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(repo.reads, 4);
      await tester.pumpWidget(const SizedBox());
    },
  );
  for (final unresolved in [false, true]) {
    test(
      'uncertainty lock clears only after durable inventory is unblocked=$unresolved',
      () async {
        final repo = InventoryOnly()..unrecognized = unresolved;
        final container = ProviderContainer(
          overrides: [
            trashRecoveryRepositoryProvider.overrideWithValue(repo),
            trashGatewayProvider.overrideWithValue(
              const UnsupportedTrashGateway(),
            ),
            galleryPermissionGatewayProvider.overrideWithValue(
              FakeGalleryPermissionGateway(),
            ),
            swipeControllerProvider.overrideWith(DoubtController.new),
          ],
        );
        addTearDown(container.dispose);
        expect(container.read(swipeControllerProvider).trashInDoubt, isTrue);
        await container.read(trashRecoveryControllerProvider.notifier).check();
        expect(
          container.read(swipeControllerProvider).trashInDoubt,
          unresolved,
        );
      },
    );
  }
  testWidgets('denied permission surface still exposes pending recovery', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        trashRecoveryControllerProvider.overrideWith(BlockedRecovery.new),
        galleryPermissionGatewayProvider.overrideWithValue(
          FakeGalleryPermissionGateway(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(galleryPermissionProvider.notifier).refresh();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const AppRouteScreen(screen: AppScreen.permission),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: GalleryTheme.light,
          routerConfig: router,
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          locale: const Locale('en'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l = GalleryLocalizations.of(
      tester.element(find.byType(AppRouteScreen)),
    );
    expect(find.text(l.recoveryPending), findsOneWidget);
    expect(find.text(l.recoveryCheckStatus), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
