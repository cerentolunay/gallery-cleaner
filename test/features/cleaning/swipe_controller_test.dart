import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/record_decision.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_read_scope.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';

import '../gallery/support/controlled_gallery_repository.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'swipe_screen_test.dart' show position;

class ControlledDecisions implements DecisionRepository {
  final calls = <DecisionCommand>[];
  final guards = <DecisionGuard>[];
  Future<Result<DecisionReceipt>> Function(DecisionCommand)? onRecord;
  @override
  Future<Result<DecisionReceipt>> record(
    DecisionCommand command, {
    required DecisionGuard isCurrent,
  }) async {
    calls.add(command);
    guards.add(isCurrent);
    return onRecord != null
        ? onRecord!(command)
        : Success(DecisionReceipt(eventId: command.eventId, sequence: 0));
  }
}

void main() {
  late ProviderContainer container;
  late FakeGalleryPermissionGateway permissions;
  late ControlledGalleryRepository gallery;
  late ControlledDecisions decisions;
  late SwipeController controller;
  setUp(() async {
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    gallery = ControlledGalleryRepository();
    decisions = ControlledDecisions();
    var nonce = 0;
    container = ProviderContainer(
      overrides: [
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        galleryRepositoryProvider.overrideWithValue(gallery),
        recordDecisionProvider.overrideWithValue(
          RecordDecision(
            decisions,
            () => (++nonce).toRadixString(16).padLeft(32, '0'),
          ),
        ),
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
    'one application lock survives denied/regrant and rejects old concurrent callers',
    () async {
      final pending = Completer<Result<DecisionReceipt>>();
      decisions.onRecord = (_) => pending.future;
      final first = controller.decide(position(), SwipeDecision.keep);
      expect(container.read(swipeControllerProvider).busy, isTrue);
      expect(await controller.decide(position(), SwipeDecision.keep), isFalse);
      permissions.access = accessFor(PermissionState.denied);
      await container.read(galleryPermissionProvider.notifier).refresh();
      permissions.access = accessFor(PermissionState.authorized);
      await container.read(galleryPermissionProvider.notifier).refresh();
      expect(
        await controller.decide(position(), SwipeDecision.candidate),
        isFalse,
      );
      expect(decisions.calls.length, 1);
      expect(decisions.guards.single(), isFalse);
      pending.complete(const Failed(Failure.galleryUnavailable));
      expect(await first, isFalse);
      expect(container.read(swipeControllerProvider).busy, isFalse);
    },
  );

  test(
    'uncertain failure retains ID and only explicit retry resubmits it',
    () async {
      decisions.onRecord = (_) async =>
          const Failed(Failure.storageUnavailable);
      expect(await controller.decide(position(), SwipeDecision.keep), isFalse);
      final command = decisions.calls.single;
      expect(container.read(swipeControllerProvider).retry, same(command));
      await Future<void>.delayed(Duration.zero);
      expect(decisions.calls.length, 1);
      expect(
        await controller.decide(position(), SwipeDecision.candidate),
        isFalse,
      );
      expect(decisions.calls.length, 1);
      decisions.onRecord = (c) async =>
          Success(DecisionReceipt(eventId: c.eventId, sequence: 0));
      expect(await controller.retry(), isTrue);
      expect(decisions.calls.last, same(command));
      expect(container.read(swipeControllerProvider).retry, isNull);
      expect(await controller.decide(position(), SwipeDecision.keep), isFalse);
      expect(decisions.calls.length, 2);
    },
  );

  test('exception preserves retry command without exposing details', () async {
    decisions.onRecord = (_) async => throw StateError('private fixture error');
    expect(await controller.decide(position(), SwipeDecision.keep), isFalse);
    expect(
      container.read(swipeControllerProvider).failure,
      Failure.storageUnavailable,
    );
    expect(container.read(swipeControllerProvider).retry, isNotNull);
  });

  test('denied access never opens the write port', () async {
    permissions.access = accessFor(PermissionState.denied);
    await container.read(galleryPermissionProvider.notifier).refresh();
    expect(await controller.decide(position(), SwipeDecision.keep), isFalse);
    expect(decisions.calls, isEmpty);
  });

  test(
    'old successful position stays locked across later library refresh',
    () async {
      expect(await controller.decide(position(), SwipeDecision.keep), isTrue);
      gallery.changes.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(
        await controller.decide(position(), SwipeDecision.candidate),
        isFalse,
      );
      expect(decisions.calls.length, 1);
    },
  );
}
