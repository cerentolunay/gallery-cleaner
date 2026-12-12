import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/review_controller.dart';
import 'package:gallery_cleaner/features/cleaning/application/record_decision.dart';
import 'package:gallery_cleaner/features/cleaning/application/undo_decision.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/undo_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/cleaning/review_providers.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_read_scope.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import '../gallery/support/controlled_gallery_repository.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'support/controlled_review_repository.dart';
import 'support/controlled_undo_repository.dart';
import 'swipe_controller_test.dart' show ControlledDecisions;
import 'swipe_screen_test.dart' show position;
import 'undo_controller_test.dart' show undoFixtureTarget;

void main() {
  late ProviderContainer container;
  late ControlledReviewRepository reviews;
  late ControlledDecisions decisions;
  late ControlledUndoRepository undo;
  late ControlledGalleryRepository gallery;
  late FakeGalleryPermissionGateway permissions;
  late SwipeController controller;
  ReviewCommand command() => ReviewCommand(
    sessionId: 'fixture-session',
    eventId: 'r1:3:${'a' * 32}',
    revision: 3,
  );
  setUp(() async {
    reviews = ControlledReviewRepository();
    decisions = ControlledDecisions();
    undo = ControlledUndoRepository();
    gallery = ControlledGalleryRepository();
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    container = ProviderContainer(
      overrides: [
        reviewControllerProvider.overrideWithValue(
          ReviewController(
            repository: reviews,
            gallery: gallery,
            gateway: const PreviewOnlyReviewGateway(),
            newNonce: () => 'a' * 32,
          ),
        ),
        recordDecisionProvider.overrideWithValue(
          RecordDecision(decisions, () => 'b' * 32),
        ),
        undoDecisionProvider.overrideWithValue(
          UndoDecision(undo, () => 'c' * 32),
        ),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        galleryRepositoryProvider.overrideWithValue(gallery),
      ],
    );
    await container.read(galleryPermissionProvider.notifier).refresh();
    container.listen(galleryReadScopeProvider, (_, _) {});
    controller = container.read(swipeControllerProvider.notifier);
  });
  tearDown(() async {
    container.dispose();
    await gallery.changes.close();
  });
  test(
    'uncertain undo blocks review until its own command is resolved',
    () async {
      undo.onUndo = (_) async => const Failed(Failure.storageUnavailable);
      await controller.undo(undoFixtureTarget());
      expect(container.read(swipeControllerProvider).undoRetry, isNotNull);
      expect(await controller.editReview(command()), isFalse);
      expect(reviews.commands, isEmpty);
    },
  );
  test(
    'pending review holds decision and undo lock across permission regrant',
    () async {
      final pending = Completer<Result<ReviewReceipt>>();
      reviews.onEdit = (_) => pending.future;
      final write = controller.editReview(command());
      expect(await controller.decide(position(), SwipeDecision.keep), isFalse);
      expect(await controller.undo(undoFixtureTarget()), isFalse);
      permissions.access = accessFor(PermissionState.denied);
      await container.read(galleryPermissionProvider.notifier).refresh();
      permissions.access = accessFor(PermissionState.authorized);
      await container.read(galleryPermissionProvider.notifier).refresh();
      expect(await controller.editReview(command()), isFalse);
      expect(reviews.commands.length, 1);
      expect(reviews.guards.single(), isFalse);
      pending.complete(const Failed(Failure.galleryUnavailable));
      await write;
      expect(container.read(swipeControllerProvider).busy, isFalse);
    },
  );
  test('pending decision blocks a review edit', () async {
    final pending = Completer<Result<DecisionReceipt>>();
    decisions.onRecord = (_) => pending.future;
    final write = controller.decide(position(), SwipeDecision.keep);
    expect(await controller.editReview(command()), isFalse);
    expect(reviews.commands, isEmpty);
    pending.complete(const Failed(Failure.galleryUnavailable));
    await write;
  });
  test('pending undo blocks a review edit', () async {
    final pending = Completer<Result<UndoReceipt>>();
    undo.onUndo = (_) => pending.future;
    final write = controller.undo(undoFixtureTarget());
    expect(await controller.editReview(command()), isFalse);
    expect(reviews.commands, isEmpty);
    pending.complete(const Failed(Failure.galleryUnavailable));
    await write;
  });
  test(
    'uncertain review only retries its exact command and never automatically',
    () async {
      reviews.onEdit = (_) async => const Failed(Failure.storageUnavailable);
      final c = command();
      expect(await controller.editReview(c), isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(reviews.commands.length, 1);
      expect(await controller.decide(position(), SwipeDecision.keep), isFalse);
      expect(await controller.undo(undoFixtureTarget()), isFalse);
      expect(await controller.editReview(command()), isFalse);
      reviews.onEdit = null;
      expect(await controller.retry(), isTrue);
      expect(reviews.commands.last, same(c));
      expect(container.read(swipeControllerProvider).reviewRetry, isNull);
    },
  );
  test(
    'unconfirmed decision or undo cannot be replaced by a review edit',
    () async {
      decisions.onRecord = (_) async =>
          const Failed(Failure.storageUnavailable);
      await controller.decide(position(), SwipeDecision.keep);
      expect(await controller.editReview(command()), isFalse);
      expect(reviews.commands, isEmpty);
    },
  );
  test(
    'mismatched receipt stays uncertain and denied access never submits',
    () async {
      reviews.onEdit = (_) async =>
          const Success(ReviewReceipt(eventId: 'wrong', changed: 1));
      expect(await controller.editReview(command()), isFalse);
      expect(container.read(swipeControllerProvider).reviewRetry, isNotNull);
      permissions.access = accessFor(PermissionState.denied);
      await container.read(galleryPermissionProvider.notifier).refresh();
      expect(await controller.retry(), isFalse);
      expect(reviews.commands.length, 1);
    },
  );
}
