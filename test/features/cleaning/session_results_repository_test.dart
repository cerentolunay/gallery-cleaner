import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_session_results_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_results_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'support/trash_execution_fixture.dart';

void main() {
  late TrashExecutionFixture f;
  late DriftSessionResultsRepository repository;
  setUp(() {
    f = TrashExecutionFixture();
    repository = DriftSessionResultsRepository(f.db);
  });
  tearDown(() => f.close());
  Future<SessionResult> detail() async =>
      (await repository.detail('decision-fixture-session')
              as Success<SessionResult?>)
          .value!;
  Future<TrashPlan> claimed({int count = 3}) async {
    final snapshot = await f.prepare(count: count);
    final plan =
        (await f.operations.begin(
                  't1:${'a' * 32}',
                  snapshot,
                  isCurrent: () => true,
                )
                as Success<TrashPlan>)
            .value;
    expect(
      await f.operations.claim(plan.batches.first, isCurrent: () => true),
      isA<Success<void>>(),
    );
    return plan;
  }

  test('missing detail and empty history are explicit', () async {
    expect(
      (await repository.detail('missing-fixture') as Success<SessionResult?>)
          .value,
      isNull,
    );
    expect(
      (await repository.history() as Success<SessionHistoryPage>).value.items,
      isEmpty,
    );
  });

  test(
    'final item decisions count undo once, independently of event volume',
    () async {
      await f.prepare();
      await f.db.customStatement(
        "UPDATE session_item SET decision=CASE ordinal WHEN 0 THEN 'keep' WHEN 1 THEN 'candidate' ELSE NULL END",
      );
      final summary = await detail();
      expect(
        [
          summary.total,
          summary.processed,
          summary.kept,
          summary.candidates,
          summary.unreviewed,
        ],
        [3, 2, 1, 1, 1],
      );
      expect(await f.count('decision_event'), 3);
      expect(summary.hasOperations, isFalse);
      expect(summary.success, 0);
      expect(summary.knownBytes, 0);
      expect(summary.unknownSizes, 0);
    },
  );

  test(
    'verified success sums metadata bytes and counts null sizes separately',
    () async {
      final plan = await claimed();
      await f.operations.record(
        plan.batches.single,
        RecordingTrashGateway.outcome(
          plan.batches.single,
          TrashItemStatus.success,
        ),
      );
      await f.operations.finish(plan.operationId);
      final summary = await detail();
      expect(summary.status, CleaningSessionStatus.completed);
      expect(
        [
          summary.success,
          summary.cancelled,
          summary.failed,
          summary.unknown,
          summary.notRequested,
        ],
        [3, 0, 0, 0, 0],
      );
      expect(summary.knownBytes, 300);
      expect(summary.unknownSizes, 1);
      expect(summary.journalUnrecognized, isFalse);
      expect(summary.candidates, 3);
    },
  );

  test(
    'mixed results remain distinct and only verified successes contribute size',
    () async {
      final plan = await claimed(count: 4), batch = plan.batches.first;
      await f.operations.record(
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
      await f.operations.finish(plan.operationId);
      final summary = await detail();
      expect(summary.status, CleaningSessionStatus.recoveryRequired);
      expect(
        [
          summary.success,
          summary.cancelled,
          summary.failed,
          summary.unknown,
          summary.notRequested,
        ],
        [1, 1, 1, 1, 0],
      );
      expect(summary.knownBytes, 100);
      expect(summary.unknownSizes, 0);
    },
  );

  test(
    'cancellation is partial and never claims space from cancelled photos',
    () async {
      final plan = await claimed();
      await f.operations.record(
        plan.batches.single,
        RecordingTrashGateway.outcome(
          plan.batches.single,
          TrashItemStatus.cancelled,
        ),
      );
      await f.operations.finish(plan.operationId);
      final summary = await detail();
      expect(summary.status, CleaningSessionStatus.partial);
      expect(
        [
          summary.success,
          summary.cancelled,
          summary.knownBytes,
          summary.unknownSizes,
        ],
        [0, 3, 0, 0],
      );
    },
  );

  test(
    'unrequested staged batches and claimed uncertainty are counted separately',
    () async {
      final plan = await claimed(count: 101);
      var summary = await detail();
      expect([summary.unknown, summary.notRequested], [100, 1]);
      await f.operations.finish(plan.operationId);
      summary = await detail();
      expect([summary.unknown, summary.notRequested], [100, 1]);
      expect(summary.journalUnrecognized, isFalse);
    },
  );

  test('aggregate items cannot double-count verified child receipts', () async {
    final plan = await claimed();
    await f.operations.record(
      plan.batches.single,
      RecordingTrashGateway.outcome(
        plan.batches.single,
        TrashItemStatus.success,
      ),
    );
    await f.operations.finish(plan.operationId);
    final member = (await f.db.select(f.db.sessionItems).get()).first;
    await f.db.customStatement(
      "INSERT INTO trash_item(operation_id,media_id,status,verified_at) VALUES (?,?,'success',0)",
      [plan.operationId, member.mediaId],
    );
    final summary = await detail();
    expect(summary.success, 3);
    expect(summary.knownBytes, 300);
    expect(summary.journalUnrecognized, isTrue);
  });

  test(
    'an unverified success is uncertain and contributes no potential bytes',
    () async {
      final plan = await claimed();
      await f.db.customStatement(
        "UPDATE trash_item SET status='success' WHERE operation_id=?",
        [plan.batches.first.operationId],
      );
      await f.db.customStatement(
        "UPDATE trash_operation SET state='UNKNOWN' WHERE id=?",
        [plan.batches.first.operationId],
      );
      final summary = await detail();
      expect(summary.success, 0);
      expect(summary.unknown, 3);
      expect(summary.knownBytes, 0);
      expect(summary.journalUnrecognized, isTrue);
    },
  );

  test(
    'duplicate child media becomes one uncertain item rather than two successes',
    () async {
      final plan = await claimed();
      await f.operations.record(
        plan.batches.single,
        RecordingTrashGateway.outcome(
          plan.batches.single,
          TrashItemStatus.success,
        ),
      );
      await f.operations.finish(plan.operationId);
      final member = (await f.db.select(f.db.sessionItems).get()).first;
      final duplicate = '${plan.operationId}.b00000001';
      await f.db.customStatement(
        "INSERT INTO trash_operation(id,session_id,state,requested_at,finished_at) VALUES (?,'decision-fixture-session','SUCCESS',0,0)",
        [duplicate],
      );
      await f.db.customStatement(
        "INSERT INTO trash_item(operation_id,media_id,status,verified_at) VALUES (?,?,'success',0)",
        [duplicate, member.mediaId],
      );
      final summary = await detail();
      expect([summary.success, summary.unknown], [2, 1]);
      expect(summary.journalUnrecognized, isTrue);
    },
  );

  test('read metadata requires no gallery or permission call', () async {
    await f.prepare();
    f.gallery.onResolve = (_) => throw StateError('Gallery must not be read');
    final resolves = f.gallery.resolves;
    expect((await detail()).total, 3);
    expect(f.gallery.resolves, resolves);
  });

  test(
    'history keyset pages have deterministic timestamp/id ordering and bounded size',
    () async {
      for (var index = 0; index < 45; index++) {
        await session(
          f.db,
          'fixture-${index.toString().padLeft(3, '0')}',
          updated: 100,
        );
      }
      for (final status in ['active', 'paused', 'review']) {
        await session(
          f.db,
          'not-history-$status',
          status: status,
          updated: 200,
        );
      }
      await session(
        f.db,
        'pending-fixture',
        status: 'recoveryRequired',
        updated: 200,
      );
      final ids = <String>[];
      SessionHistoryCursor? cursor;
      do {
        final page =
            (await repository.history(after: cursor)
                    as Success<SessionHistoryPage>)
                .value;
        expect(page.items.length, lessThanOrEqualTo(20));
        ids.addAll(page.items.map((item) => item.sessionId));
        cursor = page.next;
      } while (cursor != null);
      expect(ids, [
        'pending-fixture',
        for (var index = 44; index >= 0; index--)
          'fixture-${index.toString().padLeft(3, '0')}',
      ]);
      expect(ids.toSet().length, 46);
      for (final limit in [0, 51]) {
        expect(
          await repository.history(limit: limit),
          isA<Failed<SessionHistoryPage>>(),
        );
      }
    },
  );

  test(
    'clear preserves active sessions and media shared with retained sessions',
    () async {
      final plan = await claimed();
      await f.operations.record(
        plan.batches.single,
        RecordingTrashGateway.outcome(
          plan.batches.single,
          TrashItemStatus.cancelled,
        ),
      );
      await f.operations.finish(plan.operationId);
      final shared = (await f.db.select(f.db.sessionItems).get()).first.mediaId;
      await session(f.db, 'active-fixture', status: 'active');
      await f.db.customStatement(
        "INSERT INTO session_item(session_id,media_id,ordinal) VALUES ('active-fixture',?,0)",
        [shared],
      );
      expect((await repository.clear() as Success<int>).value, 1);
      expect(await f.count('trash_item'), 0);
      expect(await f.count('trash_operation'), 0);
      expect(await f.count('decision_event'), 0);
      expect(await f.count('cleaning_session'), 1);
      expect(await f.count('session_item'), 1);
      expect(await f.count('media_ref'), 1);
      expect((await f.db.select(f.db.mediaRefs).get()).single.id, shared);
    },
  );

  for (final damage in ['unknown', 'legacy']) {
    test('terminal markers cannot clear $damage receipt evidence', () async {
      final plan = await claimed();
      await f.operations.record(
        plan.batches.single,
        RecordingTrashGateway.outcome(
          plan.batches.single,
          TrashItemStatus.success,
        ),
      );
      await f.operations.finish(plan.operationId);
      if (damage == 'unknown') {
        await f.db.customStatement(
          "UPDATE trash_item SET status='unknown',verified_at=NULL",
        );
      } else {
        await f.db.customStatement(
          "UPDATE trash_operation SET id='legacy-finished-root' WHERE id=?",
          [plan.operationId],
        );
      }
      expect(
        await repository.clear(),
        isA<Failed<int>>().having(
          (result) => result.failure,
          'unsettled evidence',
          Failure.busy,
        ),
      );
      expect(await f.count('cleaning_session'), 1);
      expect(await f.count('session_item'), 3);
      expect(await f.count('decision_event'), 3);
      expect(await f.count('trash_operation'), 2);
      expect(await f.count('trash_item'), 3);
      expect(await f.count('media_ref'), 3);
    });
  }

  test('clear deletes undo references before their target event', () async {
    await f.prepare();
    final target = (await f.db.select(f.db.decisionEvents).get()).first;
    await f.db.customStatement(
      "INSERT INTO decision_event(event_id,session_id,media_id,sequence,created_at,undo_target) VALUES ('fixture-undo',?,?,99,0,?)",
      [target.sessionId, target.mediaId, target.eventId],
    );
    await f.db.customStatement(
      "UPDATE cleaning_session SET status='completed'",
    );
    expect((await repository.clear() as Success<int>).value, 1);
    expect(await f.count('decision_event'), 0);
    expect(await f.count('media_ref'), 0);
  });

  test(
    'global unfinished operations block clearing unrelated terminal history',
    () async {
      await f.prepare();
      await f.db.customStatement(
        "UPDATE cleaning_session SET status='completed'",
      );
      await session(f.db, 'other-fixture', status: 'partial');
      await f.db.customStatement(
        "INSERT INTO trash_operation(id,session_id,state,requested_at) VALUES ('fixture-unresolved','other-fixture','UNKNOWN',0)",
      );
      expect(
        await repository.clear(),
        isA<Failed<int>>().having((r) => r.failure, 'unresolved', Failure.busy),
      );
      expect(await f.count('cleaning_session'), 2);
      expect(await f.count('decision_event'), 3);
    },
  );

  test(
    'executing sessions without a recognized journal still block clear',
    () async {
      await session(f.db, 'terminal-fixture');
      await session(f.db, 'orphan-fixture', status: 'executing');
      expect(
        await repository.clear(),
        isA<Failed<int>>().having(
          (r) => r.failure,
          'pending session',
          Failure.busy,
        ),
      );
      expect(await f.count('cleaning_session'), 2);
    },
  );

  test(
    'delete failure rolls back events, operations, membership and sessions',
    () async {
      final plan = await claimed();
      await f.operations.record(
        plan.batches.single,
        RecordingTrashGateway.outcome(
          plan.batches.single,
          TrashItemStatus.cancelled,
        ),
      );
      await f.operations.finish(plan.operationId);
      await f.db.customStatement(
        "CREATE TEMP TRIGGER fail_clear BEFORE DELETE ON cleaning_session BEGIN SELECT RAISE(ABORT,'synthetic clear failure'); END",
      );
      expect(
        await repository.clear(),
        isA<Failed<int>>().having(
          (r) => r.failure,
          'rollback',
          Failure.storageUnavailable,
        ),
      );
      expect(await f.count('cleaning_session'), 1);
      expect(await f.count('session_item'), 3);
      expect(await f.count('decision_event'), 3);
      expect(await f.count('trash_operation'), 2);
      expect(await f.count('trash_item'), 3);
      expect((await detail()).cancelled, 3);
    },
  );

  test('empty terminal session is a real zero-result history entry', () async {
    await session(f.db, 'empty-fixture');
    final summary =
        (await repository.detail('empty-fixture') as Success<SessionResult?>)
            .value!;
    expect(
      [
        summary.total,
        summary.processed,
        summary.knownBytes,
        summary.unknownSizes,
      ],
      [0, 0, 0, 0],
    );
    expect(summary.hasOperations, isFalse);
    expect((await repository.clear() as Success<int>).value, 1);
  });

  test('closed database returns a generic storage failure', () async {
    await f.db.customSelect('SELECT 1').get();
    await f.db.close();
    expect(await repository.detail('fixture'), isA<Failed<SessionResult?>>());
  });
}

Future<void> session(
  AppDatabase db,
  String id, {
  String status = 'completed',
  int updated = 0,
}) => db.customStatement(
  'INSERT INTO cleaning_session(id,status,filter_json,created_at,updated_at) VALUES (?,?,?,0,?)',
  [id, status, '{}', updated],
);
