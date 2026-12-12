import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/record_decision.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/application/undo_decision.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/cleaning/domain/undo_repository.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_read_scope.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';

import '../gallery/support/controlled_gallery_repository.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'support/controlled_undo_repository.dart';
import 'swipe_controller_test.dart' show ControlledDecisions;
import 'swipe_screen_test.dart' show position, photoId;

UndoTarget undoFixtureTarget() => const UndoTarget(
  sessionId: 'fixture-session',
  eventId: 'fixture-original-event',
  mediaId: photoId,
  ordinal: 0,
  revision: 2,
  decision: SwipeDecision.keep,
  previousDecision: null,
);

void main() {
  late ProviderContainer container;
  late ControlledUndoRepository undo;
  late ControlledDecisions decisions;
  late FakeGalleryPermissionGateway permissions;
  late ControlledGalleryRepository gallery;
  late SwipeController controller;
  setUp(() async {
    undo = ControlledUndoRepository();
    decisions = ControlledDecisions();
    gallery = ControlledGalleryRepository();
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    container = ProviderContainer(
      overrides: [
        undoDecisionProvider.overrideWithValue(
          UndoDecision(undo, () => '0' * 32),
        ),
        recordDecisionProvider.overrideWithValue(
          RecordDecision(decisions, () => '1' * 32),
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

  test('pending decision blocks undo on the same application lock', () async {
    final pending = Completer<Result<DecisionReceipt>>();
    decisions.onRecord = (_) => pending.future;
    final writing = controller.decide(position(), SwipeDecision.keep);
    expect(await controller.undo(undoFixtureTarget()), isFalse);
    expect(undo.commands, isEmpty);
    pending.complete(const Failed(Failure.galleryUnavailable));
    await writing;
  });

  test(
    'pending undo blocks decision and second undo across permission regrant',
    () async {
      final pending = Completer<Result<UndoReceipt>>();
      undo.onUndo = (_) => pending.future;
      final writing = controller.undo(undoFixtureTarget());
      expect(
        await controller.decide(position(), SwipeDecision.candidate),
        isFalse,
      );
      expect(await controller.undo(undoFixtureTarget()), isFalse);
      permissions.access = accessFor(PermissionState.denied);
      await container.read(galleryPermissionProvider.notifier).refresh();
      permissions.access = accessFor(PermissionState.authorized);
      await container.read(galleryPermissionProvider.notifier).refresh();
      expect(await controller.undo(undoFixtureTarget()), isFalse);
      expect(undo.guards.single(), isFalse);
      expect(undo.commands.length, 1);
      expect(decisions.calls, isEmpty);
      pending.complete(const Failed(Failure.galleryUnavailable));
      await writing;
      expect(container.read(swipeControllerProvider).busy, isFalse);
    },
  );

  test(
    'uncertain undo only retries its original command; no automatic write',
    () async {
      undo.onUndo = (_) async => const Failed(Failure.storageUnavailable);
      expect(await controller.undo(undoFixtureTarget()), isFalse);
      final command = undo.commands.single;
      await Future<void>.delayed(Duration.zero);
      expect(undo.commands.length, 1);
      expect(await controller.decide(position(), SwipeDecision.keep), isFalse);
      expect(decisions.calls, isEmpty);
      undo.onUndo = null;
      expect(await controller.retry(), isTrue);
      expect(undo.commands.last, same(command));
      expect(container.read(swipeControllerProvider).undoRetry, isNull);
    },
  );

  test(
    'uncertain decision blocks undo until the original choice is resolved',
    () async {
      decisions.onRecord = (_) async =>
          const Failed(Failure.storageUnavailable);
      await controller.decide(position(), SwipeDecision.keep);
      expect(await controller.undo(undoFixtureTarget()), isFalse);
      expect(undo.commands, isEmpty);
    },
  );

  test('mismatched receipt is not accepted as an undone choice', () async {
    undo.onUndo = (c) async => Success(
      UndoReceipt(eventId: c.eventId, targetEventId: 'different', sequence: 1),
    );
    expect(await controller.undo(undoFixtureTarget()), isFalse);
    expect(container.read(swipeControllerProvider).undoRetry, isNotNull);
  });

  test('denied access never calls the undo port', () async {
    permissions.access = accessFor(PermissionState.denied);
    await container.read(galleryPermissionProvider.notifier).refresh();
    expect(await controller.undo(undoFixtureTarget()), isFalse);
    expect(undo.commands, isEmpty);
  });
}
