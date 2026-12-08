import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_permission_controller.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';

import 'support/fake_gallery_permission_gateway.dart';

void main() {
  late FakeGalleryPermissionGateway gateway;
  late ProviderContainer container;
  late GalleryPermissionController controller;

  GalleryPermissionViewState current() =>
      container.read(galleryPermissionProvider);

  setUp(() {
    gateway = FakeGalleryPermissionGateway();
    container = ProviderContainer(
      overrides: [galleryPermissionGatewayProvider.overrideWithValue(gateway)],
    );
    controller = container.read(galleryPermissionProvider.notifier);
  });

  tearDown(() => container.dispose());

  test('initial state grants no access and never prompts', () {
    expect(current().permission, PermissionState.unknown);
    expect(current().canRead, isFalse);
    expect(current().canRequest, isFalse);
    expect(gateway.checkCalls, 0);
    expect(gateway.requestCalls, 0);
  });

  for (final permission in PermissionState.values.where(
    (p) => p != PermissionState.loading,
  )) {
    test(
      'maps ${permission.name} without confusing limited with full',
      () async {
        gateway.access = accessFor(permission);
        await controller.refresh();
        expect(current().permission, permission);
        expect(
          current().canRead,
          permission == PermissionState.authorized ||
              permission == PermissionState.limited,
        );
        expect(
          current().canManageSelectedPhotos,
          permission == PermissionState.limited,
        );
        expect(gateway.requestCalls, 0);
      },
    );
  }

  test('freshest read wins when older read completes last', () async {
    final old = Completer<Result<GalleryPermissionAccess>>();
    final fresh = Completer<Result<GalleryPermissionAccess>>();
    gateway.checks.addAll([old.future, fresh.future]);
    final oldWork = controller.refresh();
    final freshWork = controller.refresh();
    fresh.complete(Success(accessFor(PermissionState.denied)));
    await freshWork;
    old.complete(Success(accessFor(PermissionState.authorized)));
    await oldWork;
    expect(current().permission, PermissionState.denied);
    expect(current().canRead, isFalse);
  });

  test('refresh removes previous grant before query completes', () async {
    gateway.access = accessFor(PermissionState.authorized);
    await controller.refresh();
    final pending = Completer<Result<GalleryPermissionAccess>>();
    gateway.checks.add(pending.future);
    final work = controller.refresh();
    expect(current().permission, PermissionState.loading);
    expect(current().access, isNull);
    expect(current().canRead, isFalse);
    pending.complete(Success(accessFor(PermissionState.denied)));
    await work;
    expect(current().permission, PermissionState.denied);
  });

  test(
    'background immediately closes access and invalidates old work',
    () async {
      gateway.access = accessFor(PermissionState.authorized);
      await controller.refresh();
      final pending = Completer<Result<GalleryPermissionAccess>>();
      gateway.checks.add(pending.future);
      final work = controller.refresh();
      controller.suspend();
      pending.complete(Success(accessFor(PermissionState.authorized)));
      await work;
      expect(current().foreground, isFalse);
      expect(current().access, isNull);
      expect(current().canRead, isFalse);
      gateway.access = accessFor(PermissionState.denied);
      await controller.resume();
      expect(current().permission, PermissionState.denied);
      expect(gateway.requestCalls, 0);
    },
  );

  test('a denied grant never auto-requests on repeated resume', () async {
    await controller.refresh();
    for (var i = 0; i < 3; i++) {
      controller.suspend();
      await controller.resume();
    }
    expect(current().permission, PermissionState.denied);
    expect(gateway.requestCalls, 0);
  });

  test(
    'duplicate request and resume during dialog stay single flight',
    () async {
      await controller.refresh();
      final pending = Completer<Result<GalleryPermissionAccess>>();
      gateway.requestResult = pending.future;
      final request = controller.requestPermission();
      await controller.requestPermission();
      expect(gateway.requestCalls, 1);
      expect(current().actionInFlight, isTrue);
      controller.suspend();
      await controller.resume();
      expect(gateway.checkCalls, 1);
      expect(current().canRead, isFalse);
      // The system action result can already be stale when it reaches Dart.
      gateway.access = accessFor(PermissionState.denied);
      pending.complete(Success(accessFor(PermissionState.authorized)));
      await request;
      expect(gateway.checkCalls, 2);
      expect(current().permission, PermissionState.denied);
      expect(current().canRead, isFalse);
    },
  );

  test(
    'settings revocation is checked after return, without a prompt',
    () async {
      gateway.access = accessFor(PermissionState.authorized);
      await controller.refresh();
      final pending = Completer<Result<void>>();
      gateway.settingsResult = pending.future;
      final work = controller.openSettings();
      expect(current().canRead, isFalse);
      controller.suspend();
      await controller.resume();
      gateway.access = accessFor(PermissionState.denied);
      pending.complete(const Success(null));
      await work;
      expect(current().permission, PermissionState.denied);
      expect(gateway.settingsCalls, 1);
      expect(gateway.requestCalls, 0);
    },
  );

  test(
    'limited reselection rechecks without treating it as full access',
    () async {
      gateway.access = accessFor(PermissionState.limited);
      await controller.refresh();
      await controller.manageSelectedPhotos();
      expect(gateway.manageCalls, 1);
      expect(gateway.requestCalls, 0);
      expect(current().permission, PermissionState.limited);
    },
  );

  test('unsupported and restricted cannot launch permission dialogs', () async {
    for (final access in [
      const GalleryPermissionAccess.unsupported(),
      accessFor(PermissionState.restricted),
    ]) {
      gateway.access = access;
      await controller.refresh();
      await controller.requestPermission();
      await controller.openSettings();
      await controller.manageSelectedPhotos();
      expect(current().canRead, isFalse);
    }
    expect(gateway.requestCalls, 0);
    expect(gateway.settingsCalls, 0);
    expect(gateway.manageCalls, 0);
  });

  test('failure and invalid native loading fail closed', () async {
    gateway.throwOnCheck = true;
    await controller.refresh();
    expect(current().canRead, isFalse);
    expect(current().problem, GalleryPermissionProblem.checkFailed);
    gateway.throwOnCheck = false;
    gateway.access = accessFor(PermissionState.loading);
    await controller.refresh();
    expect(current().permission, PermissionState.unknown);
    expect(current().canRead, isFalse);
    expect(current().problem, GalleryPermissionProblem.checkFailed);
  });

  test(
    'failed explicit action has generic error and no automatic retry',
    () async {
      await controller.refresh();
      gateway.throwOnAction = true;
      await controller.requestPermission();
      expect(current().problem, GalleryPermissionProblem.actionFailed);
      expect(current().permission, PermissionState.denied);
      expect(gateway.requestCalls, 1);
    },
  );

  test(
    'background action completion waits for resume before recheck',
    () async {
      await controller.refresh();
      final pending = Completer<Result<GalleryPermissionAccess>>();
      gateway.requestResult = pending.future;
      final work = controller.requestPermission();
      controller.suspend();
      gateway.access = accessFor(PermissionState.authorized);
      pending.complete(Success(gateway.access));
      await work;
      expect(gateway.checkCalls, 1);
      expect(current().canRead, isFalse);
      expect(current().foreground, isFalse);
      await controller.resume();
      expect(current().canRead, isTrue);
      expect(gateway.requestCalls, 1);
    },
  );

  test('completion after provider disposal has no state update', () async {
    final pending = Completer<Result<GalleryPermissionAccess>>();
    gateway.checks.add(pending.future);
    final work = controller.refresh();
    container.dispose();
    pending.complete(Success(accessFor(PermissionState.authorized)));
    await expectLater(work, completes);
  });
}
