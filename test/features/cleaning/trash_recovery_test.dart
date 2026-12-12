import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/reconcile_trash.dart';
import 'package:gallery_cleaner/features/cleaning/application/trash_work_lock.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_trash_recovery_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_recovery_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'support/trash_execution_fixture.dart';

void main() {
  late TrashExecutionFixture fixture;
  late DriftTrashRecoveryRepository repository;
  late _ReadOnlyTrashGateway gateway;
  late FakeGalleryPermissionGateway permissions;
  var nonce = 0;

  setUp(() {
    fixture = TrashExecutionFixture();
    repository = DriftTrashRecoveryRepository(
      database: fixture.db,
      clock: fixture.clock,
    );
    gateway = _ReadOnlyTrashGateway();
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    nonce = 0;
  });
  tearDown(() async {
    expect(gateway.requests, 0, reason: 'Recovery never resubmits trash');
    expect(permissions.requestCalls, 0);
    expect(permissions.settingsCalls, 0);
    expect(permissions.manageCalls, 0);
    await fixture.close();
  });

  ReconcileTrash useCase({
    TrashWorkLock? workLock,
    Duration timeout = const Duration(seconds: 65),
  }) => ReconcileTrash(
    repository: repository,
    gateway: gateway,
    permissions: permissions,
    newNonce: () => (++nonce).toRadixString(16).padLeft(32, '0'),
    workLock: workLock,
    timeout: timeout,
  );

  Future<TrashPlan> begin({int count = 3}) async {
    final snapshot = await fixture.prepare(count: count);
    return (await fixture.operations.begin(
              't1:${'a' * 32}',
              snapshot,
              isCurrent: () => true,
            )
            as Success<TrashPlan>)
        .value;
  }

  Future<TrashPlan> claimed({int count = 3}) async {
    final plan = await begin(count: count);
    expect(
      await fixture.operations.claim(plan.batches.first, isCurrent: () => true),
      isA<Success<void>>(),
    );
    return plan;
  }

  Future<TrashRecoveryReport> recover({ReconcileTrash? recovery}) async =>
      (await (recovery ?? useCase())() as Success<TrashRecoveryReport>).value;

  Future<TrashRecoveryInventory> inventory() async =>
      (await repository.inventory() as Success<TrashRecoveryInventory>).value;

  Future<TrashRecoveryOperation> take(TrashPlan plan, String lease) async =>
      (await repository.take(plan.operationId, lease: lease)
              as Success<TrashRecoveryOperation>)
          .value;

  test(
    'empty startup inventory does not touch permissions or native',
    () async {
      final report = await recover();
      expect(report.recovered, 0);
      expect(report.pending, 0);
      expect(report.blocked, isFalse);
      expect(gateway.reconciles, isEmpty);
      expect(permissions.checkCalls, 0);
    },
  );

  test(
    'crash before any claim stops staged batches without a native call',
    () async {
      final plan = await begin(count: 101);
      expect((await inventory()).operationIds, [plan.operationId]);
      final report = await recover();
      expect(report.recovered, 1);
      expect(report.pending, 0);
      expect(report.blocked, isFalse);
      expect(gateway.reconciles, isEmpty);
      expect(permissions.checkCalls, 0);
      expect(
        (await fixture.db.select(fixture.db.trashOperations).get())
            .where((row) => row.id.contains('.b'))
            .every(
              (row) => row.state == 'NOT_REQUESTED' && row.finishedAt != null,
            ),
        isTrue,
      );
      expect(
        (await fixture.position()).session.status,
        CleaningSessionStatus.partial,
      );
      expect((await inventory()).blocked, isFalse);
    },
  );

  test(
    'crash after claim reconciles its fixed batch, never the aggregate',
    () async {
      final plan = await claimed(count: 101);
      final report = await recover();
      expect(report.recovered, 1);
      expect(report.pending, 0);
      expect(gateway.reconciles, hasLength(1));
      expect(
        gateway.reconciles.single.operationId,
        plan.batches.first.operationId,
      );
      expect(gateway.reconciles.single.media, plan.batches.first.media);
      expect(gateway.reconciles.single.media, hasLength(100));
      final finalReport =
          (await fixture.operations.finish(plan.operationId)
                  as Success<TrashExecutionReport>)
              .value;
      expect(
        [finalReport.success, finalReport.notRequested, finalReport.unknown],
        [100, 1, 0],
      );
      expect(finalReport.status, TrashExecutionStatus.partial);
      expect(permissions.checkCalls, 1);
    },
  );

  test(
    'terminal receipt before finish finalizes without permission or native',
    () async {
      final plan = await claimed();
      final batch = plan.batches.single;
      expect(
        await fixture.operations.record(
          batch,
          _outcome(batch, TrashItemStatus.success),
        ),
        isA<Success<void>>(),
      );
      permissions.access = accessFor(PermissionState.denied);
      final report = await recover();
      expect(report.recovered, 1);
      expect(report.blocked, isFalse);
      expect(gateway.reconciles, isEmpty);
      expect(permissions.checkCalls, 0);
      expect(
        (await fixture.position()).session.status,
        CleaningSessionStatus.completed,
      );
      final revision = (await fixture.position()).session.revision;
      await recover();
      expect((await fixture.position()).session.revision, revision);
    },
  );

  test(
    'unknown can be checked repeatedly, then settle from verified evidence',
    () async {
      final plan = await claimed();
      gateway.onReconcile = (batch) async =>
          _outcome(batch, TrashItemStatus.unknown);
      for (var attempt = 0; attempt < 2; attempt++) {
        final report = await recover();
        expect(report.recovered, 0);
        expect(report.pending, 1);
        expect(report.blocked, isTrue);
        expect(
          (await fixture.position()).session.status,
          CleaningSessionStatus.recoveryRequired,
        );
      }
      gateway.onReconcile = (batch) async =>
          _outcome(batch, TrashItemStatus.success);
      final report = await recover();
      expect(report.recovered, 1);
      expect(report.pending, 0);
      expect(
        gateway.reconciles.map((batch) => batch.operationId),
        everyElement(plan.batches.single.operationId),
      );
      expect((await inventory()).blocked, isFalse);
    },
  );

  test(
    'existing success, cancellation and failure receipts cannot be rewritten',
    () async {
      final plan = await claimed(count: 4);
      final batch = plan.batches.single;
      await fixture.operations.record(
        batch,
        TrashResult(
          operationId: batch.operationId,
          items: {
            batch.media[0]: const TrashItemOutcome(TrashItemStatus.success),
            batch.media[1]: const TrashItemOutcome(TrashItemStatus.cancelled),
            batch.media[2]: const TrashItemOutcome(
              TrashItemStatus.failed,
              errorCode: TrashErrorCode.missingAsset,
            ),
            batch.media[3]: const TrashItemOutcome(TrashItemStatus.unknown),
          },
        ),
      );
      final before = await fixture.db.select(fixture.db.trashItems).get();
      gateway.onReconcile = (batch) async =>
          _outcome(batch, TrashItemStatus.success);
      final report = await recover();
      expect(report.blocked, isFalse);
      final after = await fixture.db.select(fixture.db.trashItems).get();
      for (final receipt in before.where((row) => row.status != 'unknown')) {
        final stored = after.singleWhere(
          (row) => row.mediaId == receipt.mediaId,
        );
        expect(stored.status, receipt.status);
        expect(stored.errorCode, receipt.errorCode);
        expect(stored.verifiedAt, receipt.verifiedAt);
      }
      expect(after.where((row) => row.status == 'success'), hasLength(2));
      expect(after.where((row) => row.status == 'cancelled'), hasLength(1));
      expect(after.where((row) => row.status == 'failed'), hasLength(1));
    },
  );

  for (final evidence in [
    'failed',
    'missing',
    'unsupported',
    'permission denied',
    'unknown',
  ]) {
    test(
      '$evidence evidence never converts historical uncertainty to terminal',
      () async {
        await claimed();
        gateway.onReconcile = (batch) async => TrashResult(
          operationId: batch.operationId,
          items: {
            for (final id in batch.media)
              id: TrashItemOutcome(
                evidence == 'unknown'
                    ? TrashItemStatus.unknown
                    : TrashItemStatus.failed,
                errorCode: switch (evidence) {
                  'missing' => TrashErrorCode.missingAsset,
                  'unsupported' => TrashErrorCode.unsupported,
                  'permission denied' => TrashErrorCode.permissionDenied,
                  _ => TrashErrorCode.unknown,
                },
              ),
          },
        );
        final report = await recover();
        expect(report.pending, 1);
        expect(report.recovered, 0);
        expect((await inventory()).blocked, isTrue);
        expect(
          (await fixture.db.select(fixture.db.trashItems).get()).every(
            (row) => row.status == 'unknown' && row.verifiedAt == null,
          ),
          isTrue,
        );
      },
    );
  }

  for (final malformed in [
    'wrong operation',
    'missing item',
    'extra item',
    'invalid success',
    'invalid cancellation',
    'throw',
  ]) {
    test('$malformed response preserves the pending barrier', () async {
      await claimed();
      gateway.onReconcile = (batch) async {
        if (malformed == 'throw') {
          throw StateError('Synthetic transport failure');
        }
        final items = {
          for (final id in batch.media)
            id: const TrashItemOutcome(TrashItemStatus.success),
        };
        if (malformed == 'missing item') items.remove(batch.media.last);
        if (malformed == 'extra item') {
          items[const MediaId(
            platform: MediaPlatform.ios,
            nativeId: 'fixture-extra',
          )] = const TrashItemOutcome(
            TrashItemStatus.success,
          );
        }
        if (malformed == 'invalid success' ||
            malformed == 'invalid cancellation') {
          items[batch.media.first] = TrashItemOutcome(
            malformed == 'invalid success'
                ? TrashItemStatus.success
                : TrashItemStatus.cancelled,
            errorCode: TrashErrorCode.unknown,
          );
        }
        return TrashResult(
          operationId: malformed == 'wrong operation'
              ? 'fixture-wrong'
              : batch.operationId,
          items: items,
        );
      };
      final report = await recover();
      expect(report.pending, 1);
      expect(report.recovered, 0);
      expect(
        (await fixture.db.select(fixture.db.trashItems).get()).every(
          (row) => row.status == 'unknown',
        ),
        isTrue,
      );
    });
  }

  test(
    'timeout stays pending after a late success, with no automatic second check',
    () async {
      await claimed();
      final pending = Completer<TrashResult>();
      gateway.onReconcile = (_) => pending.future;
      final report = await recover(
        recovery: useCase(timeout: const Duration(milliseconds: 5)),
      );
      expect(report.pending, 1);
      pending.complete(
        _outcome(gateway.reconciles.single, TrashItemStatus.success),
      );
      await Future<void>.delayed(Duration.zero);
      expect(gateway.reconciles, hasLength(1));
      expect((await inventory()).blocked, isTrue);
      expect(
        (await fixture.db.select(fixture.db.trashItems).get()).every(
          (row) => row.status == 'unknown',
        ),
        isTrue,
      );
    },
  );

  for (final access in [
    PermissionState.denied,
    PermissionState.restricted,
    PermissionState.unknown,
  ]) {
    test(
      '$access leaves claimed batch pending without a native check',
      () async {
        await claimed();
        permissions.access = accessFor(access);
        final report = await recover();
        expect(report.pending, 1);
        expect(report.recovered, 0);
        expect(gateway.reconciles, isEmpty);
        expect(permissions.checkCalls, 1);
        expect((await inventory()).blocked, isTrue);
      },
    );
  }

  test(
    'permission check failure does not treat an invisible photo as removed',
    () async {
      await claimed();
      permissions.throwOnCheck = true;
      final report = await recover();
      expect(report.pending, 1);
      expect(gateway.reconciles, isEmpty);
      expect((await inventory()).blocked, isTrue);
    },
  );

  test(
    'unsupported capability keeps old work unknown without platform calls',
    () async {
      await claimed();
      gateway.capability = TrashCapability.unsupported;
      final report = await recover();
      expect(report.pending, 1);
      expect(gateway.reconciles, isEmpty);
      expect((await inventory()).blocked, isTrue);
    },
  );

  test(
    'verified cancellation settles only the claimed batch and stops the remainder',
    () async {
      final plan = await claimed(count: 101);
      gateway.onReconcile = (batch) async =>
          _outcome(batch, TrashItemStatus.cancelled);
      final report = await recover();
      expect(report.blocked, isFalse);
      expect(gateway.reconciles, hasLength(1));
      final result =
          (await fixture.operations.finish(plan.operationId)
                  as Success<TrashExecutionReport>)
              .value;
      expect(
        [result.cancelled, result.notRequested, result.unknown],
        [100, 1, 0],
      );
      expect(
        (await fixture.db.select(fixture.db.sessionItems).get()).every(
          (row) => row.decision == 'candidate',
        ),
        isTrue,
      );
    },
  );

  test(
    'shared work lock rejects recovery while a live executor owns it',
    () async {
      await claimed();
      final lock = TrashWorkLock();
      final owner = lock.acquire()!;
      final result = await useCase(workLock: lock)();
      expect(
        result,
        isA<Failed<TrashRecoveryReport>>().having(
          (value) => value.failure,
          'shared lock',
          Failure.busy,
        ),
      );
      expect(gateway.reconciles, isEmpty);
      expect(permissions.checkCalls, 0);
      expect(lock.busy, isTrue);
      lock.release(Object());
      expect(lock.busy, isTrue);
      lock.release(owner);
      expect(
        (await recover(recovery: useCase(workLock: lock))).blocked,
        isFalse,
      );
      expect(lock.busy, isFalse);
    },
  );

  test(
    'two recovery instances sharing a lock cannot check the same batch concurrently',
    () async {
      await claimed();
      final lock = TrashWorkLock();
      final entered = Completer<void>();
      final pending = Completer<TrashResult>();
      gateway.onReconcile = (_) {
        entered.complete();
        return pending.future;
      };
      final first = useCase(workLock: lock)();
      await entered.future;
      final second = await useCase(workLock: lock)();
      expect(
        second,
        isA<Failed<TrashRecoveryReport>>().having(
          (value) => value.failure,
          'single flight',
          Failure.busy,
        ),
      );
      pending.complete(
        _outcome(gateway.reconciles.single, TrashItemStatus.success),
      );
      expect(await first, isA<Success<TrashRecoveryReport>>());
      expect(gateway.reconciles, hasLength(1));
      expect(lock.busy, isFalse);
    },
  );

  test(
    'a superseded persisted lease cannot overwrite newer recovery evidence',
    () async {
      final plan = await claimed();
      final first = await take(plan, 'b' * 32);
      final second = await take(plan, 'c' * 32);
      final result = _outcome(plan.batches.single, TrashItemStatus.success);
      expect(
        await repository.apply(first, {result.operationId: result}),
        isA<Failed<TrashExecutionReport>>().having(
          (value) => value.failure,
          'lease',
          Failure.busy,
        ),
      );
      expect((await inventory()).blocked, isTrue);
      final applied = await repository.apply(second, {
        result.operationId: result,
      });
      expect(applied, isA<Success<TrashExecutionReport>>());
      expect((await inventory()).blocked, isFalse);
    },
  );

  test(
    'DB result write failure rolls back receipts and preserves the barrier',
    () async {
      await claimed();
      await fixture.db.customStatement(
        'CREATE TEMP TRIGGER fail_recovery BEFORE UPDATE ON trash_item '
        "BEGIN SELECT RAISE(ABORT,'synthetic recovery failure'); END",
      );
      final lock = TrashWorkLock();
      final result = await useCase(workLock: lock)();
      expect(
        result,
        isA<Failed<TrashRecoveryReport>>().having(
          (value) => value.failure,
          'storage',
          Failure.storageUnavailable,
        ),
      );
      expect((await inventory()).blocked, isTrue);
      expect(
        (await fixture.db.select(fixture.db.trashItems).get()).every(
          (row) => row.status == 'unknown' && row.verifiedAt == null,
        ),
        isTrue,
      );
      expect(lock.busy, isFalse);
      expect(gateway.reconciles, hasLength(1));
    },
  );

  for (final orphan in ['legacy root', 'orphan child']) {
    test('$orphan is reported as unrecognized and never sent native', () async {
      await fixture.prepare();
      final id = orphan == 'legacy root'
          ? 'legacy-fixture-operation'
          : 't1:${'d' * 32}.b00000000';
      await fixture.db.customStatement(
        'INSERT INTO trash_operation (id,session_id,state,requested_at) '
        "VALUES (?,'decision-fixture-session','UNKNOWN',0)",
        [id],
      );
      final found = await inventory();
      expect(found.unrecognized, isTrue);
      expect(found.blocked, isTrue);
      final report = await recover();
      expect(report.unrecognized, isTrue);
      expect(report.blocked, isTrue);
      expect(gateway.reconciles, isEmpty);
    });
  }

  test(
    'invalid lease cannot take or alter a valid pending operation',
    () async {
      final plan = await claimed();
      expect(
        await repository.take(plan.operationId, lease: 'invalid-fixture-lease'),
        isA<Failed<TrashRecoveryOperation>>().having(
          (value) => value.failure,
          'lease format',
          Failure.eventConflict,
        ),
      );
      expect((await inventory()).operationIds, [plan.operationId]);
    },
  );
}

TrashResult _outcome(TrashBatch batch, TrashItemStatus status) => TrashResult(
  operationId: batch.operationId,
  items: {for (final id in batch.media) id: TrashItemOutcome(status)},
);

final class _ReadOnlyTrashGateway implements TrashGateway {
  TrashCapability capability = TrashCapability.supported;
  final reconciles = <TrashBatch>[];
  int requests = 0;
  Future<TrashResult> Function(TrashBatch)? onReconcile;

  @override
  Future<TrashCapability> capabilities() async => capability;

  @override
  Future<TrashResult> requestTrash({
    required String operationId,
    required List<MediaId> assetIds,
  }) async {
    requests++;
    throw StateError('Recovery must never submit a trash request');
  }

  @override
  Future<TrashResult> reconcile({
    required String operationId,
    required List<MediaId> assetIds,
  }) async {
    final batch = TrashBatch(operationId: operationId, media: assetIds);
    reconciles.add(batch);
    return onReconcile == null
        ? _outcome(batch, TrashItemStatus.success)
        : await onReconcile!(batch);
  }
}
