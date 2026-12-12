import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/review_controller.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_read_scope.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import '../gallery/support/controlled_gallery_repository.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'support/controlled_review_repository.dart';
import 'swipe_screen_test.dart' show position;
import 'undo_controller_test.dart' show undoFixtureTarget;

void main() {
  late ControlledReviewRepository repository;
  late ControlledGalleryRepository gallery;
  late FakeGalleryPermissionGateway permissions;
  late ProviderContainer container;
  late SwipeController controller;
  late ReviewPage page;
  setUp(() async {
    repository = ControlledReviewRepository();
    gallery = ControlledGalleryRepository();
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    container = ProviderContainer(
      overrides: [
        reviewRepositoryProvider.overrideWithValue(repository),
        galleryRepositoryProvider.overrideWithValue(gallery),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        decisionNonceProvider.overrideWithValue(() => '1' * 32),
      ],
    );
    await container.read(galleryPermissionProvider.notifier).refresh();
    container.listen(galleryReadScopeProvider, (_, _) {});
    controller = container.read(swipeControllerProvider.notifier);
    page =
        (await repository.page((
                  sessionId: 'fixture-session',
                  after: null,
                  revision: null,
                ))
                as Success<ReviewPage>)
            .value;
  });
  tearDown(() async {
    container.dispose();
    await gallery.changes.close();
  });

  test(
    'pending review edit shares lock with decision, undo and mode changes',
    () async {
      final pending = Completer<Result<ReviewReceipt>>();
      repository.onEdit = (_) => pending.future;
      final writing = controller.editReview(page);
      expect(await controller.editReview(page), isFalse);
      expect(await controller.decide(position(), SwipeDecision.keep), isFalse);
      expect(await controller.undo(undoFixtureTarget()), isFalse);
      expect(await controller.openReview(page.sessionId), isNull);
      expect(await controller.leaveReview(page.sessionId), isNull);
      expect(repository.commands.length, 1);
      pending.complete(
        Success(ReviewReceipt(repository.commands.single.eventId, 1)),
      );
      expect(await writing, isTrue);
      expect(container.read(swipeControllerProvider).unresolved, isFalse);
    },
  );

  test(
    'unconfirmed edit retains exact command; no automatic retry or other writes',
    () async {
      repository.onEdit = (_) async => const Failed(Failure.storageUnavailable);
      expect(await controller.editReview(page), isFalse);
      final original = repository.commands.single;
      await Future<void>.delayed(Duration.zero);
      expect(repository.commands.length, 1);
      expect(
        container.read(swipeControllerProvider).reviewRetry,
        same(original),
      );
      expect(
        await controller.decide(position(), SwipeDecision.candidate),
        isFalse,
      );
      expect(await controller.undo(undoFixtureTarget()), isFalse);
      expect(await controller.editReview(page), isFalse);
      repository.onEdit = (c) async => Success(ReviewReceipt(c.eventId, 1));
      expect(await controller.retry(), isTrue);
      expect(repository.commands.last, same(original));
    },
  );

  test(
    'permission revoke and regrant does not release pending write or its original fence',
    () async {
      final pending = Completer<Result<ReviewReceipt>>();
      repository.onEdit = (_) => pending.future;
      final writing = controller.editReview(page);
      permissions.access = accessFor(PermissionState.denied);
      await container.read(galleryPermissionProvider.notifier).refresh();
      permissions.access = accessFor(PermissionState.authorized);
      await container.read(galleryPermissionProvider.notifier).refresh();
      expect(repository.guards.single(), isFalse);
      expect(await controller.editReview(page), isFalse);
      pending.complete(const Failed(Failure.galleryUnavailable));
      expect(await writing, isFalse);
      expect(container.read(swipeControllerProvider).reviewRetry, isNull);
    },
  );

  test('library change invalidates pending edit fence', () async {
    final pending = Completer<Result<ReviewReceipt>>();
    repository.onEdit = (_) => pending.future;
    final writing = controller.editReview(page);
    gallery.changes.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(repository.guards.single(), isFalse);
    pending.complete(const Failed(Failure.galleryUnavailable));
    await writing;
  });

  test('blocked page and denied access never invoke writer', () async {
    repository.blocked = true;
    page =
        (await repository.page((
                  sessionId: page.sessionId,
                  after: null,
                  revision: null,
                ))
                as Success<ReviewPage>)
            .value;
    expect(await controller.editReview(page), isFalse);
    permissions.access = accessFor(PermissionState.denied);
    await container.read(galleryPermissionProvider.notifier).refresh();
    expect(await controller.editReview(page), isFalse);
    expect(repository.commands, isEmpty);
  });
}
