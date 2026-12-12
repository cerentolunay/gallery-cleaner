import 'dart:async';
import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/execute_trash.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'support/trash_execution_fixture.dart';

void main() {
  late TrashExecutionFixture f;
  setUp(() => f = TrashExecutionFixture());
  tearDown(() => f.close());
  Future<TrashExecutionReport> execute(
    ReviewSnapshot snapshot, {
    ExecuteTrash? useCase,
    DecisionGuard? current,
    Future<bool> Function()? refresh,
  }) async =>
      (await (useCase ?? f.useCase())(
                snapshot,
                confirmed: true,
                isCurrent: current ?? () => true,
                refreshAccess: refresh,
              )
              as Success<TrashExecutionReport>)
          .value;

  for (final gate in ['app cancel', 'disabled', 'unsupported']) {
    test('$gate never writes a journal or calls native', () async {
      final snapshot = await f.prepare();
      if (gate == 'unsupported') {
        f.trash.capability = TrashCapability.unsupported;
      }
      final result = await f.useCase(enabled: gate != 'disabled')(
        snapshot,
        confirmed: gate != 'app cancel',
        isCurrent: () => true,
      );
      expect(result, isA<Failed<TrashExecutionReport>>());
      expect(await f.count('trash_operation'), 0);
      expect(f.trash.requests, isEmpty);
      expect(f.trash.reconciles, 0);
    });
  }
  for (final change in [
    'missing',
    'favorite',
    'unknown favorite',
    'wrong identity',
    'access lost',
  ]) {
    test(
      'fresh $change rejects the complete snapshot without subsetting',
      () async {
        final snapshot = await f.prepare();
        f.gallery.missing = change == 'missing';
        f.gallery.favorite = change == 'favorite'
            ? true
            : change == 'unknown favorite'
            ? null
            : false;
        if (change == 'wrong identity') {
          f.gallery.onResolve = (_) async => Success(
            MediaRef(
              id: MediaId(
                platform: MediaPlatform.ios,
                nativeId: 'synthetic-wrong',
              ),
              isFavorite: false,
            ),
          );
        }
        final result = await f.useCase()(
          snapshot,
          confirmed: true,
          isCurrent: () => change != 'access lost',
        );
        expect(result, isA<Failed<TrashExecutionReport>>());
        expect(await f.count('trash_operation'), 0);
        expect(f.trash.requests, isEmpty);
      },
    );
  }
  test(
    '201 items: REQUESTED is committed before each sequential native call',
    () async {
      final snapshot = await f.prepare(count: 201);
      f.trash.onRequest = (batch) async {
        final rows = await f.db.select(f.db.trashOperations).get();
        expect(rows.length, 4); // aggregate + 3 immutable batches
        expect(
          rows.singleWhere((r) => r.id == batch.operationId).state,
          'REQUESTED',
        );
        expect(
          rows.singleWhere((r) => !r.id.contains('.b')).state,
          'REQUESTED',
        );
        expect(
          (await f.position()).session.status,
          CleaningSessionStatus.executing,
        );
        expect(await f.count('trash_item'), 201);
        expect(() => batch.media.clear(), throwsUnsupportedError);
        return RecordingTrashGateway.outcome(batch, TrashItemStatus.success);
      };
      final report = await execute(snapshot);
      expect(f.trash.requests.map((b) => b.media.length), [100, 100, 1]);
      expect(f.trash.requests.expand((b) => b.media).toList(), snapshot.media);
      expect(f.trash.requests.map((b) => b.operationId).toSet().length, 3);
      expect(report.success, 201);
      expect(report.status, TrashExecutionStatus.completed);
      expect(
        (await f.position()).session.status,
        CleaningSessionStatus.completed,
      );
      expect((await f.position()).session.revision, 5);
      expect(
        (await f.db.select(f.db.trashItems).get()).every(
          (i) => i.verifiedAt?.isUtc == true,
        ),
        isTrue,
      );
      expect(
        await f.db.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      expect(f.trash.reconciles, 0);
    },
  );
  test(
    'double confirm and another use case instance cannot duplicate native work',
    () async {
      final snapshot = await f.prepare();
      final pending = Completer<TrashResult>(), entered = Completer<void>();
      f.trash.onRequest = (batch) {
        entered.complete();
        return pending.future;
      };
      final uc = f.useCase();
      final first = uc(snapshot, confirmed: true, isCurrent: () => true);
      await entered.future;
      for (final competing in [uc, f.useCase()]) {
        expect(
          await competing(snapshot, confirmed: true, isCurrent: () => true),
          isA<Failed<TrashExecutionReport>>().having(
            (e) => e.failure,
            'fence',
            Failure.busy,
          ),
        );
      }
      expect(f.trash.requests.length, 1);
      pending.complete(
        RecordingTrashGateway.outcome(
          f.trash.requests.single,
          TrashItemStatus.success,
        ),
      );
      expect(await first, isA<Success<TrashExecutionReport>>());
      expect(
        await uc(snapshot, confirmed: true, isCurrent: () => true),
        isA<Failed<TrashExecutionReport>>(),
      );
      expect(f.trash.requests.length, 1);
    },
  );
  for (final status in [
    TrashItemStatus.cancelled,
    TrashItemStatus.failed,
    TrashItemStatus.unknown,
  ]) {
    test(
      '$status stops remaining batches and preserves all candidate decisions',
      () async {
        final snapshot = await f.prepare(count: 201);
        f.trash.onRequest = (batch) async => RecordingTrashGateway.outcome(
          batch,
          f.trash.requests.length == 1 ? TrashItemStatus.success : status,
        );
        final report = await execute(snapshot);
        expect(f.trash.requests.length, 2);
        expect(report.success, 100);
        expect(report.cancelled, status == TrashItemStatus.cancelled ? 100 : 0);
        expect(report.failed, status == TrashItemStatus.failed ? 100 : 0);
        expect(report.unknown, status == TrashItemStatus.unknown ? 100 : 0);
        expect(report.notRequested, 1);
        expect(
          report.status,
          status == TrashItemStatus.unknown
              ? TrashExecutionStatus.recoveryRequired
              : TrashExecutionStatus.partial,
        );
        final items = await f.db.select(f.db.sessionItems).get();
        expect(items.every((r) => r.decision == 'candidate'), isTrue);
        expect(await f.count('decision_event'), 3);
        final staged = (await f.db.select(f.db.trashOperations).get())
            .singleWhere((o) => o.id.endsWith('.b00000002'));
        expect(staged.state, 'NOT_REQUESTED');
        expect(staged.finishedAt, isNotNull);
        expect(f.trash.reconciles, 0);
      },
    );
  }
  test('mixed item results never label the entire batch successful', () async {
    final snapshot = await f.prepare();
    f.trash.onRequest = (batch) async => TrashResult(
      operationId: batch.operationId,
      items: {
        batch.media[0]: const TrashItemOutcome(TrashItemStatus.success),
        batch.media[1]: const TrashItemOutcome(TrashItemStatus.cancelled),
        batch.media[2]: const TrashItemOutcome(
          TrashItemStatus.failed,
          errorCode: TrashErrorCode.permissionDenied,
        ),
      },
    );
    final report = await execute(snapshot);
    expect(
      [
        report.success,
        report.cancelled,
        report.failed,
        report.unknown,
        report.notRequested,
      ],
      [1, 1, 1, 0, 0],
    );
    expect(report.status, TrashExecutionStatus.partial);
  });
  for (final invalid in [
    'throw',
    'wrong operation',
    'missing item',
    'extra item',
    'invalid success',
  ]) {
    test('$invalid becomes UNKNOWN without retry', () async {
      final snapshot = await f.prepare(count: 101);
      f.trash.onRequest = (batch) async {
        if (invalid == 'throw') throw StateError('Synthetic transport failure');
        final items = {
          for (final id in batch.media)
            id: const TrashItemOutcome(TrashItemStatus.success),
        };
        if (invalid == 'missing item') items.remove(batch.media.last);
        if (invalid == 'extra item') {
          items[const MediaId(
            platform: MediaPlatform.ios,
            nativeId: 'synthetic-extra',
          )] = const TrashItemOutcome(
            TrashItemStatus.success,
          );
        }
        if (invalid == 'invalid success') {
          items[batch.media.first] = const TrashItemOutcome(
            TrashItemStatus.success,
            errorCode: TrashErrorCode.unknown,
          );
        }
        return TrashResult(
          operationId: invalid == 'wrong operation'
              ? 'wrong'
              : batch.operationId,
          items: items,
        );
      };
      final report = await execute(snapshot);
      expect(
        [report.success, report.unknown, report.notRequested],
        [0, 100, 1],
      );
      expect(report.status, TrashExecutionStatus.recoveryRequired);
      expect(f.trash.requests.length, 1);
      expect(f.trash.reconciles, 0);
    });
  }
  test(
    'timeout and a late successful future never change UNKNOWN or start another batch',
    () async {
      final snapshot = await f.prepare(count: 101);
      final late = Completer<TrashResult>();
      f.trash.onRequest = (_) => late.future;
      final report = await execute(
        snapshot,
        useCase: f.useCase(nativeTimeout: const Duration(milliseconds: 5)),
      );
      expect(report.unknown, 100);
      late.complete(
        RecordingTrashGateway.outcome(
          f.trash.requests.single,
          TrashItemStatus.success,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(f.trash.requests.length, 1);
      expect(
        (await f.operations.finish(report.operationId)
                as Success<TrashExecutionReport>)
            .value
            .unknown,
        100,
      );
      expect(
        (await f.db.select(f.db.trashOperations).get())
            .where((r) => r.finishedAt == null)
            .length,
        2,
      );
    },
  );
  test(
    'permission loss after native success persists success and stops the next batch',
    () async {
      final snapshot = await f.prepare(count: 101);
      var current = true;
      f.trash.onRequest = (batch) async {
        current = false;
        return RecordingTrashGateway.outcome(batch, TrashItemStatus.success);
      };
      final report = await execute(snapshot, current: () => current);
      expect(
        [report.success, report.notRequested, report.unknown],
        [100, 1, 0],
      );
      expect(f.trash.requests.length, 1);
    },
  );
  test(
    'read-only permission refresh can reopen the access gate between batches',
    () async {
      final snapshot = await f.prepare(count: 101);
      var current = true, refreshes = 0;
      f.trash.onRequest = (batch) async {
        current = false;
        return RecordingTrashGateway.outcome(batch, TrashItemStatus.success);
      };
      final report = await execute(
        snapshot,
        current: () => current,
        refresh: () async {
          refreshes++;
          current = true;
          return true;
        },
      );
      expect(report.success, 101);
      expect(refreshes, 1);
    },
  );
  test('new favorite during OS confirmation protects the next batch', () async {
    final snapshot = await f.prepare(count: 101);
    f.trash.onRequest = (batch) async {
      f.gallery.favorite = true;
      return RecordingTrashGateway.outcome(batch, TrashItemStatus.success);
    };
    final report = await execute(snapshot);
    expect([report.success, report.notRequested], [100, 1]);
    expect(f.trash.requests.length, 1);
  });
  for (final changed in ['revision', 'subset', 'reorder', 'duplicate']) {
    test(
      'atomic begin rejects $changed and rolls all journal rows back',
      () async {
        final original = await f.prepare();
        final media = original.media.toList();
        if (changed == 'subset') media.removeLast();
        if (changed == 'reorder') {
          final first = media.removeAt(0);
          media.add(first);
        }
        if (changed == 'duplicate') media.add(media.first);
        final snapshot = ReviewSnapshot(
          sessionId: original.sessionId,
          revision: original.revision + (changed == 'revision' ? 1 : 0),
          media: media,
          knownBytes: 0,
          unknownSizes: media.length,
        );
        final result = await f.useCase()(
          snapshot,
          confirmed: true,
          isCurrent: () => true,
        );
        expect(result, isA<Failed<TrashExecutionReport>>());
        expect(await f.count('trash_operation'), 0);
        expect(await f.count('trash_item'), 0);
        expect(
          (await f.position()).session.status,
          CleaningSessionStatus.review,
        );
        expect(f.trash.requests, isEmpty);
      },
    );
  }
  test('begin rolls back on revocation inside the transaction', () async {
    final snapshot = await f.prepare(count: 101);
    var guards = 0;
    final result = await f.operations.begin(
      't1:${'f' * 32}',
      snapshot,
      isCurrent: () => ++guards < 5,
    );
    expect(result, isA<Failed<TrashPlan>>());
    expect(await f.count('trash_operation'), 0);
    expect((await f.position()).session.revision, 3);
  });
  test(
    'out-of-order, repeated and changed-payload claims are rejected',
    () async {
      final snapshot = await f.prepare(count: 101);
      final plan =
          (await f.operations.begin(
                    't1:${'f' * 32}',
                    snapshot,
                    isCurrent: () => true,
                  )
                  as Success<TrashPlan>)
              .value;
      expect(
        await f.operations.claim(plan.batches.last, isCurrent: () => true),
        isA<Failed<void>>(),
      );
      expect(
        await f.operations.claim(
          TrashBatch(
            operationId: plan.batches.first.operationId,
            media: plan.batches.first.media.reversed.toList(),
          ),
          isCurrent: () => true,
        ),
        isA<Failed<void>>(),
      );
      expect(
        await f.operations.claim(plan.batches.first, isCurrent: () => true),
        isA<Success<void>>(),
      );
      expect(
        await f.operations.claim(plan.batches.first, isCurrent: () => true),
        isA<Failed<void>>(),
      );
      final report =
          (await f.operations.finish(plan.operationId)
                  as Success<TrashExecutionReport>)
              .value;
      expect([report.unknown, report.notRequested], [100, 1]);
    },
  );
  test(
    'lost begin acknowledgement never sends native and keeps the durable barrier',
    () async {
      final snapshot = await f.prepare();
      final repository = LostBeginAcknowledgement(f.operations);
      expect(
        await f.useCase(repository: repository)(
          snapshot,
          confirmed: true,
          isCurrent: () => true,
        ),
        isA<Failed<TrashExecutionReport>>(),
      );
      expect(await f.count('trash_operation'), 2);
      expect(f.trash.requests, isEmpty);
      expect(
        await f.useCase()(snapshot, confirmed: true, isCurrent: () => true),
        isA<Failed<TrashExecutionReport>>(),
      );
      expect(f.trash.requests, isEmpty);
    },
  );
  for (final stage in ['claim', 'record', 'finish']) {
    test(
      '$stage DB failure stops without native retry or another batch',
      () async {
        final snapshot = await f.prepare(count: 101);
        final predicate = stage == 'claim'
            ? "NEW.state='REQUESTED' AND NEW.id LIKE '%.b%'"
            : stage == 'record'
            ? "NEW.state='SUCCESS' AND NEW.id LIKE '%.b%'"
            : "NEW.id NOT LIKE '%.b%'";
        await f.db.customStatement(
          'CREATE TEMP TRIGGER fail_journal BEFORE UPDATE ON trash_operation '
          "WHEN $predicate BEGIN SELECT RAISE(ABORT,'synthetic failure'); END",
        );
        final result = await f.useCase()(
          snapshot,
          confirmed: true,
          isCurrent: () => true,
        );
        expect(
          result,
          isA<Failed<TrashExecutionReport>>().having(
            (e) => e.failure,
            'failure',
            Failure.storageUnavailable,
          ),
        );
        expect(
          f.trash.requests.length,
          stage == 'claim'
              ? 0
              : stage == 'record'
              ? 1
              : 2,
        );
        expect(
          (await f.position()).session.status,
          CleaningSessionStatus.executing,
        );
        expect(
          (await f.db.select(f.db.trashOperations).get()).any(
            (o) => o.finishedAt == null,
          ),
          isTrue,
        );
        expect(f.trash.reconciles, 0);
      },
    );
  }
  test(
    'process restart keeps REQUESTED and rejects execution rather than resending',
    () async {
      await f.close();
      final temp = await Directory.systemTemp.createTemp(
        'gallery-eng21-synthetic-',
      );
      addTearDown(() async {
        final resolved = await temp.resolveSymbolicLinks();
        final tempRoot = await Directory.systemTemp.resolveSymbolicLinks();
        if (Directory(resolved).parent.path.toLowerCase() !=
                tempRoot.toLowerCase() ||
            !resolved
                .split(Platform.pathSeparator)
                .last
                .startsWith('gallery-eng21-synthetic-')) {
          throw StateError(
            'Refusing to remove a directory outside this fixture',
          );
        }
        await Directory(resolved).delete(recursive: true);
      });
      final file = File('${temp.path}/synthetic.sqlite');
      f = TrashExecutionFixture(executor: NativeDatabase(file));
      final snapshot = await f.prepare();
      final plan =
          (await f.operations.begin(
                    't1:${'e' * 32}',
                    snapshot,
                    isCurrent: () => true,
                  )
                  as Success<TrashPlan>)
              .value;
      await f.operations.claim(plan.batches.single, isCurrent: () => true);
      await f.close();
      final reopened = AppDatabase(NativeDatabase(file));
      addTearDown(reopened.close);
      final repository = DriftTrashOperationRepository(
        database: reopened,
        clock: f.clock,
      );
      final uc = f.useCase(repository: repository);
      expect(
        await uc(snapshot, confirmed: true, isCurrent: () => true),
        isA<Failed<TrashExecutionReport>>(),
      );
      expect(f.trash.requests, isEmpty);
      expect(
        (await reopened.select(reopened.trashOperations).get()).every(
          (o) => o.state == 'REQUESTED',
        ),
        isTrue,
      );
      expect(f.trash.reconciles, 0);
    },
  );
  test(
    'another session with an unfinished operation blocks begin globally',
    () async {
      final snapshot = await f.prepare();
      await f.db.customStatement(
        "INSERT INTO cleaning_session (id,status,filter_json,created_at,updated_at,revision) SELECT 'other-fixture','review',filter_json,created_at,updated_at,0 FROM cleaning_session LIMIT 1",
      );
      await f.db.customStatement(
        "INSERT INTO trash_operation (id,session_id,state,requested_at) VALUES ('other-fixture-op','other-fixture','UNKNOWN',0)",
      );
      final result = await f.useCase()(
        snapshot,
        confirmed: true,
        isCurrent: () => true,
      );
      expect(
        result,
        isA<Failed<TrashExecutionReport>>().having(
          (e) => e.failure,
          'global fence',
          Failure.busy,
        ),
      );
      expect(await f.count('trash_operation'), 1);
      expect(f.trash.requests, isEmpty);
    },
  );
  test(
    'a terminal batch cannot be overwritten and finish is revision-idempotent',
    () async {
      final snapshot = await f.prepare();
      final report = await execute(snapshot);
      final batch = f.trash.requests.single;
      expect(
        await f.operations.record(
          batch,
          RecordingTrashGateway.outcome(batch, TrashItemStatus.unknown),
        ),
        isA<Failed<void>>(),
      );
      final again =
          await f.operations.finish(report.operationId)
              as Success<TrashExecutionReport>;
      expect(again.value.success, 3);
      expect((await f.position()).session.revision, 5);
      expect(
        (await f.db.select(f.db.trashItems).get()).every(
          (i) => i.status == 'success',
        ),
        isTrue,
      );
    },
  );
}

class LostBeginAcknowledgement implements TrashOperationRepository {
  LostBeginAcknowledgement(this.inner);
  final TrashOperationRepository inner;
  @override
  Future<Result<TrashPlan>> begin(
    String id,
    ReviewSnapshot snapshot, {
    required DecisionGuard isCurrent,
  }) async {
    final result = await inner.begin(id, snapshot, isCurrent: isCurrent);
    return result is Success<TrashPlan>
        ? const Failed(Failure.storageUnavailable)
        : result;
  }

  @override
  Future<Result<void>> claim(
    TrashBatch batch, {
    required DecisionGuard isCurrent,
  }) => inner.claim(batch, isCurrent: isCurrent);
  @override
  Future<Result<void>> record(TrashBatch batch, TrashResult result) =>
      inner.record(batch, result);
  @override
  Future<Result<TrashExecutionReport>> finish(String operationId) =>
      inner.finish(operationId);
}
