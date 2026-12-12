import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_undo_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/cleaning/domain/undo_repository.dart';

import 'decision_repository_test.dart'
    show LostDecisionAcknowledgement, RevokeBeforeDecisionCommit;
import 'support/decision_fixture.dart';

void main() {
  late DecisionFixture f;
  DriftUndoRepository repository() =>
      DriftUndoRepository(database: f.db, gallery: f.gallery, clock: f.clock);
  setUp(() => f = DecisionFixture());
  tearDown(() => f.close());
  Future<UndoTarget?> latest() async =>
      (await repository().latest('decision-fixture-session')
              as Success<UndoTarget?>)
          .value;
  UndoCommand command(UndoTarget target, {int nonce = 1}) => UndoCommand(
    sessionId: target.sessionId,
    targetEventId: target.eventId,
    revision: target.revision,
    eventId:
        'u1:${target.revision}:${nonce.toRadixString(16).padLeft(32, '0')}',
  );
  Future<void> decide({
    SwipeDecision decision = SwipeDecision.keep,
    int nonce = 1,
  }) async {
    final c = f.command(await f.position(), decision: decision, nonce: nonce);
    expect(await f.repository.record(c, isCurrent: () => true), isA<Success>());
  }

  Future<Result<UndoReceipt>> write(UndoCommand c) =>
      repository().undo(c, isCurrent: () => true);

  test('first card has no undo target and never fabricates one', () async {
    await f.start();
    expect(await latest(), isNull);
    expect(await repository().latest('unknown'), isA<Success<UndoTarget?>>());
    expect(await f.count('decision_event'), 0);
  });

  test('multiple undo is LIFO and never undoes compensation events', () async {
    await f.start();
    await decide();
    await decide(decision: SwipeDecision.candidate, nonce: 2);
    final original = await f.db.select(f.db.decisionEvents).get();
    final second = (await latest())!;
    expect(second.ordinal, 1);
    expect(await write(command(second)), isA<Success<UndoReceipt>>());
    expect((await f.position()).session.cursor, 1);
    expect((await f.position()).session.revision, 3);
    final first = (await latest())!;
    expect(first.eventId, original.first.eventId);
    expect(await write(command(first)), isA<Success<UndoReceipt>>());
    final position = await f.position();
    expect(position.session.cursor, 0);
    expect(position.session.revision, 4);
    expect(await latest(), isNull);
    final events = await (f.db.select(
      f.db.decisionEvents,
    )..orderBy([(t) => OrderingTerm.asc(t.sequence)])).get();
    expect(events.length, 4);
    expect(
      events.take(2).map((e) => e.eventId),
      original.map((e) => e.eventId),
    );
    expect(events.skip(2).map((e) => e.undoTarget), [
      original.last.eventId,
      original.first.eventId,
    ]);
    expect(events.skip(2).every((e) => e.newDecision == null), isTrue);
    expect(
      (await f.db.select(f.db.sessionItems).get()).every(
        (e) => e.decision == null,
      ),
      isTrue,
    );
    expect(await f.db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    expect(await f.count('trash_operation'), 0);
  });

  test(
    'review undo restores last photo and reopens ACTIVE; redo is a new event',
    () async {
      await f.start();
      for (var i = 0; i < 3; i++) {
        await decide(nonce: i + 1);
      }
      expect((await f.position()).session.status, CleaningSessionStatus.review);
      final target = (await latest())!;
      await write(command(target));
      var position = await f.position();
      expect(position.session.status, CleaningSessionStatus.active);
      expect(position.session.cursor, 2);
      expect(position.current!.id, target.mediaId);
      await decide(decision: SwipeDecision.candidate, nonce: 9);
      expect((await latest())!.eventId, isNot(target.eventId));
      await write(command((await latest())!));
      position = await f.position();
      expect(position.session.cursor, 2);
      expect(await f.count('decision_event'), 6);
    },
  );

  test('paused undo preserves pause instead of implicitly resuming', () async {
    await f.start();
    await decide();
    await f.db.customStatement(
      "UPDATE cleaning_session SET status='paused', revision=revision+1",
    );
    await write(command((await latest())!));
    expect((await f.position()).session.status, CleaningSessionStatus.paused);
    expect((await f.position()).session.cursor, 0);
  });

  test('same undo ID replays even after source access is revoked', () async {
    await f.start();
    await decide();
    final c = command((await latest())!);
    final first = await write(c) as Success<UndoReceipt>;
    final replay =
        await repository().undo(c, isCurrent: () => false)
            as Success<UndoReceipt>;
    expect(replay.value.sequence, first.value.sequence);
    expect(await f.count('decision_event'), 2);
    expect((await f.position()).session.revision, 2);
  });

  test(
    'undo ID cannot be reused for a different target/session/revision',
    () async {
      await f.start();
      await decide();
      final c = command((await latest())!);
      await write(c);
      for (final other in [
        UndoCommand(
          sessionId: c.sessionId,
          targetEventId: 'other',
          eventId: c.eventId,
          revision: c.revision,
        ),
        UndoCommand(
          sessionId: 'other',
          targetEventId: c.targetEventId,
          eventId: c.eventId,
          revision: c.revision,
        ),
        UndoCommand(
          sessionId: c.sessionId,
          targetEventId: c.targetEventId,
          eventId: c.eventId,
          revision: c.revision + 1,
        ),
      ]) {
        expect(
          await write(other),
          isA<Failed<UndoReceipt>>().having(
            (e) => e.failure,
            'failure',
            Failure.eventConflict,
          ),
        );
      }
      expect(await f.count('decision_event'), 2);
    },
  );

  test('stale target or command cannot undo a more recent choice', () async {
    await f.start();
    await decide();
    final c = command((await latest())!);
    await decide(nonce: 2);
    expect(
      await write(c),
      isA<Failed<UndoReceipt>>().having(
        (e) => e.failure,
        'failure',
        Failure.staleRevision,
      ),
    );
    expect(await f.count('decision_event'), 2);
  });

  test(
    'concurrent same ID is idempotent; different IDs cannot double compensate',
    () async {
      await f.start();
      await decide();
      final target = (await latest())!;
      final c = command(target);
      final same = await Future.wait([write(c), write(c)]);
      expect(same, everyElement(isA<Success<UndoReceipt>>()));
      expect(
        await write(command(target, nonce: 9)),
        isA<Failed<UndoReceipt>>(),
      );
      expect(await f.count('decision_event'), 2);
    },
  );

  for (final status in [
    'executing',
    'completed',
    'partial',
    'recoveryRequired',
  ]) {
    test('$status forbids undo', () async {
      await f.start();
      await decide();
      final c = command((await latest())!);
      await f.db.customStatement('UPDATE cleaning_session SET status=?', [
        status,
      ]);
      expect(await latest(), isNull);
      expect(await write(c), isA<Failed<UndoReceipt>>());
      expect(await f.count('decision_event'), 1);
    });
  }

  for (final finished in [false, true]) {
    test('native operation history finished=$finished forbids undo', () async {
      await f.start();
      await decide();
      final c = command((await latest())!);
      await f.db.customStatement(
        'INSERT INTO trash_operation (id,session_id,state,requested_at,finished_at) '
        'VALUES (?,?,?,0,?)',
        [
          'fixture-operation',
          c.sessionId,
          finished ? 'success' : 'requested',
          finished ? 1 : null,
        ],
      );
      expect(await latest(), isNull);
      expect(await write(c), isA<Failed<UndoReceipt>>());
      expect(await f.count('decision_event'), 1);
    });
  }

  test(
    'missing media can still restore the DB cursor without native reading',
    () async {
      await f.start();
      await decide();
      f.gallery.missing = true;
      final reads = f.gallery.resolves;
      final target = (await latest())!;
      expect(await write(command(target)), isA<Success<UndoReceipt>>());
      expect(f.gallery.resolves, reads);
      expect((await f.position()).current!.id, target.mediaId);
    },
  );

  test('previous non-null decision is restored as an inverse event', () async {
    await f.start();
    await decide(decision: SwipeDecision.candidate);
    await f.db.customStatement(
      "UPDATE decision_event SET previous_decision='keep'",
    );
    await write(command((await latest())!));
    expect((await f.db.select(f.db.sessionItems).get()).first.decision, 'keep');
    final inverse = (await f.db.select(f.db.decisionEvents).get()).last;
    expect(inverse.previousDecision, 'candidate');
    expect(inverse.newDecision, 'keep');
  });

  test('restoring CANDIDATE obeys fresh favorite protection', () async {
    await f.start();
    await decide();
    await f.db.customStatement(
      "UPDATE decision_event SET previous_decision='candidate'",
    );
    final c = command((await latest())!);
    f.gallery.favorite = null;
    expect(
      await write(c),
      isA<Failed<UndoReceipt>>().having(
        (e) => e.failure,
        'failure',
        Failure.favoriteProtected,
      ),
    );
    expect(await f.count('decision_event'), 1);
    f.gallery.favorite = false;
    expect(await write(c), isA<Success<UndoReceipt>>());
    expect(
      (await f.db.select(f.db.sessionItems).get()).first.decision,
      'candidate',
    );
  });

  for (final table in ['session_item', 'cleaning_session']) {
    test(
      '$table failure rolls back compensation, cursor and decision',
      () async {
        await f.start();
        await decide();
        final c = command((await latest())!);
        await f.db.customStatement(
          'CREATE TEMP TRIGGER fixture_abort BEFORE UPDATE ON $table '
          "BEGIN SELECT RAISE(ABORT, 'synthetic failure'); END",
        );
        expect(
          await write(c),
          isA<Failed<UndoReceipt>>().having(
            (e) => e.failure,
            'failure',
            Failure.storageUnavailable,
          ),
        );
        expect(await f.count('decision_event'), 1);
        expect((await f.position()).session.cursor, 1);
        expect((await f.position()).session.revision, 1);
        expect(
          (await f.db.select(f.db.sessionItems).get()).first.decision,
          'keep',
        );
        await f.db.customStatement('DROP TRIGGER fixture_abort');
        expect(await write(c), isA<Success<UndoReceipt>>());
        expect(await f.count('decision_event'), 2);
      },
    );
  }

  test(
    'revocation at the final fence rolls back the complete inverse',
    () async {
      await f.close();
      final fence = RevokeBeforeDecisionCommit();
      f = DecisionFixture(
        executor: NativeDatabase.memory().interceptWith(fence),
      );
      await f.start();
      await decide();
      final c = command((await latest())!);
      fence.armed = true;
      expect(
        await repository().undo(c, isCurrent: () => !fence.revoked),
        isA<Failed<UndoReceipt>>().having(
          (e) => e.failure,
          'failure',
          Failure.galleryUnavailable,
        ),
      );
      expect(fence.revoked, isTrue);
      expect(await f.count('decision_event'), 1);
      expect((await f.position()).session.cursor, 1);
    },
  );

  test('lost acknowledgement replays the single committed inverse', () async {
    await f.close();
    final ack = LostUndoAcknowledgement();
    f = DecisionFixture(executor: NativeDatabase.memory().interceptWith(ack));
    await f.start();
    await decide();
    final c = command((await latest())!);
    ack.inject = true;
    expect(
      await write(c),
      isA<Failed<UndoReceipt>>().having(
        (e) => e.failure,
        'failure',
        Failure.storageUnavailable,
      ),
    );
    expect(await f.count('decision_event'), 2);
    expect((await f.position()).session.cursor, 0);
    ack.inject = false;
    expect(await write(c), isA<Success<UndoReceipt>>());
    expect(await f.count('decision_event'), 2);
  });

  test('undo history and receipt survive file close/reopen', () async {
    await f.close();
    final directory = await Directory.systemTemp.createTemp('eng17-fixture-');
    final file = File('${directory.path}/fixture.sqlite');
    f = DecisionFixture(executor: NativeDatabase(file));
    try {
      await f.start();
      await decide();
      final c = command((await latest())!);
      await write(c);
      await f.close();
      f = DecisionFixture(executor: NativeDatabase(file));
      expect(await write(c), isA<Success<UndoReceipt>>());
      expect(await latest(), isNull);
      expect((await f.position()).session.cursor, 0);
      expect(await f.count('decision_event'), 2);
    } finally {
      await f.close();
      expect(
        directory.absolute.path.startsWith(Directory.systemTemp.absolute.path),
        isTrue,
      );
      await directory.delete(recursive: true);
    }
  });
}

class LostUndoAcknowledgement extends LostDecisionAcknowledgement {
  bool inject = false;
  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    final id = await executor.runInsert(statement, args);
    if (inject &&
        statement.contains('"decision_event"') &&
        statement.contains('"undo_target"')) {
      armed = true;
    }
    return id;
  }
}
