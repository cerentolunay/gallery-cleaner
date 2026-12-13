import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:gallery_cleaner/main_android_trash_orchestration_probe.dart'
    as screen;
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/eng21_orchestration_probe.dart';
import 'package:gallery_cleaner/features/cleaning/application/reconcile_trash.dart';
import 'package:gallery_cleaner/features/cleaning/data/android_eng21_fixture_store.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_trash_recovery_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/eng21_fixture_port.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'support/trash_execution_fixture.dart';

class _Permissions implements GalleryPermissionGateway {
  bool granted = true;
  int requests = 0;
  @override
  Future<Result<GalleryPermissionAccess>> check() async => Success(
    GalleryPermissionAccess(
      permission: granted ? PermissionState.limited : PermissionState.denied,
    ),
  );
  @override
  Future<Result<GalleryPermissionAccess>> request() {
    requests++;
    return check();
  }

  @override
  Future<Result<void>> openSettings() async =>
      const Failed(Failure.galleryUnavailable);
  @override
  Future<Result<void>> manageSelectedPhotos() async =>
      const Failed(Failure.galleryUnavailable);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('gallery_cleaner/eng21_fixtures.v1');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final catalog = {
    'refs': [
      for (var i = 0; i < 201; i++)
        {
          'platform': 'android',
          'nativeId': '${50000 + i}',
          'volume': 'external_primary',
        },
    ],
  };
  late TrashExecutionFixture f;
  late AndroidEng21FixtureStore store;
  late _Permissions permission;
  late Eng21OrchestrationProbe probe;
  int nonce = 0;
  var foreground = true;
  setUp(() {
    f = TrashExecutionFixture();
    permission = _Permissions();
    nonce = 0;
    foreground = true;
    store = AndroidEng21FixtureStore(database: f.db, channel: channel);
    messenger.setMockMethodCallHandler(channel, (_) async => catalog);
    probe = Eng21OrchestrationProbe(
      fixtures: store,
      isForeground: () => foreground,
      repository: f.operations,
      gallery: f.gallery,
      gateway: f.trash,
      permissions: permission,
      newNonce: () => (++nonce).toRadixString(16).padLeft(32, '0'),
      recovery: (gateway, lock) => ReconcileTrash(
        repository: DriftTrashRecoveryRepository(
          database: f.db,
          clock: f.clock,
        ),
        gateway: gateway,
        permissions: permission,
        newNonce: () => (++nonce).toRadixString(16).padLeft(32, '0'),
        workLock: lock,
      ),
    );
  });
  tearDown(() async {
    probe.dispose();
    messenger.setMockMethodCallHandler(channel, null);
    await f.close();
  });
  test(
    'prepare and app cancel create no product operations or native request',
    () async {
      await probe.initialize();
      await probe.prepare();
      await probe.run(confirmed: false);
      expect(probe.count, 201);
      expect(probe.message, contains('APP_CANCEL_OK'));
      expect(f.trash.requests, isEmpty);
      expect(await f.count('trash_operation'), 0);
      expect(await f.count('cleaning_session'), 0);
      expect(permission.requests, 0);
    },
  );
  test(
    'all three scenarios preserve real SQLite receipts and exact batch order',
    () async {
      await probe.initialize();
      await probe.prepare();
      var scenario = Eng21Scenario.cancelFirst, inScenario = 0;
      f.trash.onRequest = (batch) async {
        expect(await store.committed(batch.operationId, batch.media), isTrue);
        inScenario++;
        final status =
            scenario == Eng21Scenario.cancelFirst ||
                (scenario == Eng21Scenario.partialSecond && inScenario == 2)
            ? TrashItemStatus.cancelled
            : TrashItemStatus.success;
        return RecordingTrashGateway.outcome(batch, status);
      };
      for (final next in Eng21Scenario.values) {
        scenario = next;
        inScenario = 0;
        expect(probe.progress!.next, next);
        await probe.run(confirmed: true);
        expect(probe.message, contains('SCENARIO_OK'));
        expect(next.accepts(probe.progress!.reports[next]!), isTrue);
      }
      expect(probe.progress!.complete, isTrue);
      expect(probe.progress!.pending, isFalse);
      expect(f.trash.requests.map((r) => r.media.length), [
        100,
        100,
        100,
        100,
        1,
      ]);
      expect(f.trash.requests.last.media.single.nativeId, '50200');
      expect(await f.count('media_ref'), 201);
      expect(await f.count('session_item'), 503);
      expect(await f.count('trash_operation'), 11);
      expect(await f.count('decision_event'), 0);
      expect(
        (await f.db.select(f.db.trashOperations).get()).every(
          (r) => r.finishedAt != null,
        ),
        isTrue,
      );
      final before = f.trash.requests.length;
      await probe.initialize();
      await probe.run(confirmed: true);
      await probe.reconcile();
      expect(f.trash.requests.length, before);
      expect(f.trash.reconciles, 0);
    },
  );
  test('pending restart can only inspect and never resubmit', () async {
    await probe.prepare();
    final ids = (await store.catalog())!;
    final snapshot = await store.stage(Eng21Scenario.cancelFirst, [
      for (final id in ids) MediaRef(id: id, isFavorite: false),
    ]);
    final plan =
        (await f.operations.begin(
                  't1:${'f' * 32}',
                  snapshot,
                  isCurrent: () => true,
                )
                as Success)
            .value;
    await f.operations.claim(plan.batches.first, isCurrent: () => true);
    await probe.initialize();
    await probe.run(confirmed: true);
    expect(probe.progress!.pending, isTrue);
    expect(probe.canRun, isFalse);
    expect(f.trash.requests, isEmpty);
    expect(await f.count('trash_operation'), 4);
    await probe.reconcile();
    expect(f.trash.requests, isEmpty);
    expect(probe.progress!.pending, isTrue);
    expect(await f.count('trash_operation'), 4);
  });
  test(
    'unexpected system approval stops the scripted test without extra windows',
    () async {
      await probe.prepare();
      await probe.run(
        confirmed: true,
      ); // fake returns success, while this phase expected cancel.
      expect(f.trash.requests.length, 1);
      expect(
        probe.progress!.reports[Eng21Scenario.cancelFirst]!.notRequested,
        101,
      );
      expect(probe.progress!.unexpected, isTrue);
      expect(probe.canRun, isFalse);
      await probe.run(confirmed: true);
      expect(f.trash.requests.length, 1);
    },
  );
  test('changed verification catalog cannot stage an operation', () async {
    await probe.prepare();
    final altered = {
      'refs': [
        (catalog['refs'] as List).first,
        ...(catalog['refs'] as List).skip(2),
        (catalog['refs'] as List)[1],
      ],
    };
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'validate' ? altered : catalog,
    );
    await probe.run(confirmed: true);
    expect(f.trash.requests, isEmpty);
    expect(await f.count('cleaning_session'), 0);
  });
  test(
    'late favorite protects the complete selection before staging',
    () async {
      await probe.prepare();
      f.gallery.favorite = true;
      await probe.run(confirmed: true);
      expect(f.trash.requests, isEmpty);
      expect(await f.count('cleaning_session'), 0);
    },
  );
  test('concurrent confirm cannot create a second operation', () async {
    await probe.prepare();
    final validation = Completer<Object?>(), entered = Completer<void>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'validate') {
        entered.complete();
        return validation.future;
      }
      return catalog;
    });
    f.trash.onRequest = (batch) async =>
        RecordingTrashGateway.outcome(batch, TrashItemStatus.cancelled);
    final first = probe.run(confirmed: true);
    await entered.future;
    await probe.run(confirmed: true);
    expect(f.trash.requests, isEmpty);
    validation.complete(catalog);
    await first;
    expect(f.trash.requests.length, 1);
    expect(await f.count('trash_operation'), 4);
  });
  test(
    'fixture store refuses out-of-order scenario and altered remaining set',
    () async {
      await probe.prepare();
      final ids = (await store.catalog())!;
      await expectLater(
        store.stage(Eng21Scenario.partialSecond, [
          for (final id in ids) MediaRef(id: id, isFavorite: false),
        ]),
        throwsStateError,
      );
      await expectLater(
        store.stage(Eng21Scenario.cancelFirst, [
          for (final id in ids.reversed) MediaRef(id: id, isFavorite: false),
        ]),
        throwsStateError,
      );
      expect(await f.count('cleaning_session'), 0);
    },
  );
  test(
    'malformed fixture catalogs are refused without writes or requests',
    () async {
      await probe.prepare();
      expect(probe.count, 201);
      for (final raw in [
        null,
        {'refs': []},
        {
          'refs': [
            ...(catalog['refs'] as List).skip(1),
            (catalog['refs'] as List)[1],
          ],
        },
      ]) {
        messenger.setMockMethodCallHandler(channel, (_) async => raw);
        await probe.prepare();
        expect(probe.count, 0);
        expect(await f.count('cleaning_session'), 0);
        expect(f.trash.requests, isEmpty);
      }
    },
  );
  testWidgets('test controls rebuild safely after pause and resume', (
    tester,
  ) async {
    await tester.runAsync(probe.prepare);
    foreground = false;
    await tester.pumpWidget(
      MaterialApp(
        home: screen.Eng21ProbeScreen(probe: probe, close: () async {}),
      ),
    );
    await tester.runAsync(() async {
      final until = DateTime.now().add(const Duration(seconds: 3));
      while (probe.busy && DateTime.now().isBefore(until)) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });
    await tester.pumpAndSettle();
    final action = find.widgetWithText(
      FilledButton,
      Eng21Scenario.cancelFirst.label,
    );
    expect(tester.widget<FilledButton>(action).onPressed, isNull);
    // Paused apps do not render frames. Assert the visible state after resume.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    foreground = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.widget<FilledButton>(action).onPressed, isNotNull);
    expect(f.trash.requests, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
