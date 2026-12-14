import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/swipe_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/photo_card.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'review_screen_integration_test.dart' show ReviewHarness;
import 'support/trash_execution_fixture.dart';
import 'trash_execution_test.dart' show LostBeginAcknowledgement;
import 'swipe_screen_test.dart' show Harness;

void main() {
  testWidgets(
    'a preview with an excluded favorite cannot submit a partial candidate set',
    (tester) async {
      final h = ReviewHarness(), trash = RecordingTrashGateway();
      await h.open(tester, trashEnabled: true, trash: trash);
      final page = (await tester.runAsync(() => h.f.page()))!;
      final protectedId = page.items.first.media.id;
      h.f.gallery.onResolve = (id) async =>
          Success(MediaRef(id: id, isFavorite: id == protectedId));
      await h.tap(tester, h.l10n.reviewPrepare);
      expect(
        find.textContaining(h.l10n.reviewSelection(2, 1, 0)),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, h.l10n.reviewSystemAction),
            )
            .onPressed,
        isNull,
      );
      await h.tap(tester, h.l10n.commonCancel);
      expect(trash.requests, isEmpty);
      expect(trash.checks, 0);
      expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
    },
  );
  testWidgets('uncertainty disables swipe decisions while allowing exit', (
    tester,
  ) async {
    final h = Harness();
    await h.open(tester, trashInDoubt: true, production: true);
    final l = GalleryLocalizations.of(tester.element(find.byType(SwipeScreen)));
    expect(tester.widget<PhotoCard>(find.byType(PhotoCard)).enabled, isFalse);
    expect(find.text(l.trashUncertain), findsOneWidget);
    await tester.ensureVisible(find.byTooltip(l.goHome));
    await tester.tap(find.byTooltip(l.goHome));
    await tester.pumpAndSettle();
    expect(h.backs, 1);
  });
  testWidgets(
    'lost DB acknowledgement keeps an app-wide recovery lock after refresh',
    (tester) async {
      final h = ReviewHarness(), trash = RecordingTrashGateway();
      final operations = LostBeginAcknowledgement(
        DriftTrashOperationRepository(database: h.f.db, clock: h.f.clock),
      );
      await h.open(
        tester,
        trashEnabled: true,
        trash: trash,
        operations: operations,
      );
      await h.tap(tester, h.l10n.reviewPrepare);
      final snapshot = h.f.gateway.snapshots.single;
      await h.tap(tester, h.l10n.reviewSystemAction);
      expect(find.text(h.l10n.trashUncertain), findsOneWidget);
      expect(h.container.read(swipeControllerProvider).trashInDoubt, isTrue);
      await h.container.read(galleryPermissionProvider.notifier).refresh();
      await h.idle(tester);
      final controller = h.container.read(swipeControllerProvider.notifier);
      expect(await controller.retry(), isFalse);
      await controller.executeTrash(snapshot);
      expect(trash.requests, isEmpty);
      expect(await tester.runAsync(() => h.f.count('trash_operation')), 2);
    },
  );
  testWidgets('app confirmation cancel never creates an operation', (
    tester,
  ) async {
    final h = ReviewHarness(), trash = RecordingTrashGateway();
    await h.open(tester, trashEnabled: true, trash: trash);
    await h.tap(tester, h.l10n.reviewPrepare);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(trash.requests, isEmpty);
    await h.tap(tester, h.l10n.commonCancel);
    expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
    expect(trash.requests, isEmpty);
  });
  testWidgets(
    'permission change while confirming disables the stale snapshot',
    (tester) async {
      final h = ReviewHarness(), trash = RecordingTrashGateway();
      await h.open(tester, trashEnabled: true, trash: trash);
      await h.tap(tester, h.l10n.reviewPrepare);
      h.permissions.access = accessFor(PermissionState.denied);
      await h.container.read(galleryPermissionProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, h.l10n.reviewSystemAction),
            )
            .onPressed,
        isNull,
      );
      h.permissions.access = accessFor(PermissionState.authorized);
      await h.container.read(galleryPermissionProvider.notifier).refresh();
      await h.idle(tester);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, h.l10n.reviewSystemAction),
            )
            .onPressed,
        isNull,
      );
      await h.tap(tester, h.l10n.commonCancel);
      expect(trash.requests, isEmpty);
      expect(h.permissions.requestCalls, 0);
    },
  );
  testWidgets(
    'pending system call shares the write lock across undo/edit/double confirm',
    (tester) async {
      final h = ReviewHarness(), trash = RecordingTrashGateway();
      final pending = Completer<TrashResult>();
      trash.onRequest = (_) => pending.future;
      await h.open(tester, trashEnabled: true, trash: trash);
      final target = await tester.runAsync(
        () => h.container.read(
          undoTargetProvider('decision-fixture-session').future,
        ),
      );
      final page = (await tester.runAsync(() => h.f.page()))!;
      await h.tap(tester, h.l10n.reviewPrepare);
      final snapshot = h.f.gateway.snapshots.single;
      await tester.ensureVisible(find.text(h.l10n.reviewSystemAction));
      await tester.tap(find.text(h.l10n.reviewSystemAction));
      for (var i = 0; i < 200 && trash.requests.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump(const Duration(milliseconds: 5));
      }
      expect(trash.requests.length, 1);
      final controller = h.container.read(swipeControllerProvider.notifier);
      expect(await controller.editReview(page), isFalse);
      expect(target, isNotNull);
      expect(await controller.undo(target!), isFalse);
      await controller.executeTrash(snapshot);
      expect(trash.requests.length, 1);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(h.backs, 0);
      pending.complete(
        RecordingTrashGateway.outcome(
          trash.requests.single,
          TrashItemStatus.cancelled,
        ),
      );
      await h.idle(tester);
      expect(find.text(h.l10n.trashPartial), findsOneWidget);
      expect(find.text(h.l10n.trashCounts(0, 3, 0, 0, 0)), findsOneWidget);
      expect(await tester.runAsync(() => h.f.count('decision_event')), 3);
      expect(trash.requests.length, 1);
      expect(tester.takeException(), isNull);
    },
  );
  for (final language in ['tr', 'en']) {
    for (final status in [TrashItemStatus.success, TrashItemStatus.unknown]) {
      testWidgets(
        '$language $status result at 320px/200 percent and uncertainty blocks retry',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final h = ReviewHarness(), trash = RecordingTrashGateway();
          trash.onRequest = (batch) async =>
              RecordingTrashGateway.outcome(batch, status);
          await h.open(
            tester,
            language: language,
            scale: 2,
            trashEnabled: true,
            trash: trash,
          );
          await h.tap(tester, h.l10n.reviewPrepare);
          await h.tap(tester, h.l10n.reviewSystemAction);
          final state = h.container.read(swipeControllerProvider);
          expect(
            state.trashReport?.status,
            status == TrashItemStatus.success
                ? TrashExecutionStatus.completed
                : TrashExecutionStatus.recoveryRequired,
          );
          expect(
            find.text(
              status == TrashItemStatus.success
                  ? h.l10n.trashComplete
                  : h.l10n.trashUncertain,
            ),
            findsOneWidget,
          );
          if (status == TrashItemStatus.unknown) {
            expect(state.trashInDoubt, isTrue);
            expect(
              await h.container.read(swipeControllerProvider.notifier).retry(),
              isFalse,
            );
            await h.container
                .read(galleryPermissionProvider.notifier)
                .refresh();
            await h.idle(tester);
            expect(
              h.container.read(swipeControllerProvider).trashInDoubt,
              isTrue,
            );
            expect(trash.requests.length, 1);
            await tester.tap(find.byTooltip(h.l10n.commonBack));
            await h.idle(tester);
            expect(h.backs, 1);
            expect(
              h.container.read(swipeControllerProvider).trashInDoubt,
              isTrue,
            );
            await h.container
                .read(swipeControllerProvider.notifier)
                .executeTrash(h.f.gateway.snapshots.single);
            expect(trash.requests.length, 1);
          }
          expect(find.byType(Image), findsNothing);
          expect(trash.reconciles, 0);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
