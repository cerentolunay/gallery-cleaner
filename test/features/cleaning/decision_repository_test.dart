import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';

import 'support/decision_fixture.dart';

void main() {
  late DecisionFixture f;
  setUp(() => f = DecisionFixture());
  tearDown(() => f.close());
  Future<Result<DecisionReceipt>> write(DecisionCommand c) =>
      f.repository.record(c, isCurrent: () => true);

  test(
    'keep/candidate atomically append events and advance into review',
    () async {
      var position = await f.start();
      for (var i = 0; i < 3; i++) {
        final receipt = await write(
          f.command(
            position,
            nonce: i + 1,
            decision: i == 1 ? SwipeDecision.candidate : SwipeDecision.keep,
          ),
        );
        expect(receipt, isA<Success<DecisionReceipt>>());
        expect((receipt as Success<DecisionReceipt>).value.sequence, i);
        position = await f.position();
        expect(position.session.revision, i + 1);
        expect(position.session.cursor, i == 2 ? null : i + 1);
      }
      expect(position.session.status, CleaningSessionStatus.review);
      expect(await f.count('decision_event'), 3);
      expect(
        (await f.db.select(f.db.sessionItems).get()).map((e) => e.decision),
        ['keep', 'candidate', 'keep'],
      );
      expect(await f.count('trash_operation'), 0);
      expect(
        await f.db.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    },
  );

  test(
    'same event replays its receipt even after access/media disappears',
    () async {
      final c = f.command(await f.start());
      final first = (await write(c) as Success<DecisionReceipt>).value;
      f.gallery.missing = true;
      final calls = f.gallery.resolves;
      final replay = await f.repository.record(c, isCurrent: () => false);
      expect(
        (replay as Success<DecisionReceipt>).value.sequence,
        first.sequence,
      );
      expect(f.gallery.resolves, calls);
      expect(await f.count('decision_event'), 1);
    },
  );

  test(
    'event ID cannot be reused for a different payload or revision',
    () async {
      final c = f.command(await f.start());
      await write(c);
      for (final changed in [
        DecisionCommand(
          sessionId: c.sessionId,
          mediaId: c.mediaId,
          eventId: c.eventId,
          revision: c.revision,
          decision: SwipeDecision.candidate,
        ),
        DecisionCommand(
          sessionId: 'other',
          mediaId: c.mediaId,
          eventId: c.eventId,
          revision: c.revision,
          decision: c.decision,
        ),
        DecisionCommand(
          sessionId: c.sessionId,
          mediaId: const MediaId(
            platform: MediaPlatform.ios,
            nativeId: 'fixture',
          ),
          eventId: c.eventId,
          revision: c.revision,
          decision: c.decision,
        ),
        DecisionCommand(
          sessionId: c.sessionId,
          mediaId: c.mediaId,
          eventId: c.eventId,
          revision: c.revision + 1,
          decision: c.decision,
        ),
      ]) {
        expect(
          await write(changed),
          isA<Failed<DecisionReceipt>>().having(
            (e) => e.failure,
            'failure',
            Failure.eventConflict,
          ),
        );
      }
      expect(await f.count('decision_event'), 1);
    },
  );

  test('concurrent identical commands produce one event', () async {
    final c = f.command(await f.start());
    final results = await Future.wait([write(c), write(c)]);
    expect(results, everyElement(isA<Success<DecisionReceipt>>()));
    expect(await f.count('decision_event'), 1);
    expect((await f.position()).session.cursor, 1);
  });

  test('two distinct IDs for one revision cannot both commit', () async {
    final p = await f.start();
    final results = await Future.wait([
      write(f.command(p)),
      write(f.command(p, nonce: 2)),
    ]);
    expect(results.whereType<Success<DecisionReceipt>>().length, 1);
    expect(
      results.whereType<Failed<DecisionReceipt>>().single.failure,
      Failure.staleRevision,
    );
    expect(await f.count('decision_event'), 1);
  });

  for (final status in CleaningSessionStatus.values.where(
    (s) => s != CleaningSessionStatus.active,
  )) {
    test('$status rejects a new decision', () async {
      final c = f.command(await f.start());
      await f.db.customUpdate(
        'UPDATE cleaning_session SET status = ?',
        variables: [Variable<String>(status.name)],
      );
      expect(
        await write(c),
        isA<Failed<DecisionReceipt>>().having(
          (e) => e.failure,
          'failure',
          Failure.invalidSessionState,
        ),
      );
      expect(await f.count('decision_event'), 0);
    });
  }

  for (final favorite in [true, null]) {
    test(
      'fresh favorite=$favorite blocks candidate but permits keep',
      () async {
        final p = await f.start();
        f.gallery.favorite = favorite;
        expect(
          await write(f.command(p, decision: SwipeDecision.candidate)),
          isA<Failed<DecisionReceipt>>().having(
            (e) => e.failure,
            'failure',
            Failure.favoriteProtected,
          ),
        );
        expect(
          await write(f.command(p, nonce: 2)),
          isA<Success<DecisionReceipt>>(),
        );
        expect(await f.count('decision_event'), 1);
      },
    );
  }

  test(
    'wrong current tuple is rejected even with a matching native ID',
    () async {
      final c = f.command(await f.start());
      final wrong = DecisionCommand(
        sessionId: c.sessionId,
        mediaId: MediaId(
          platform: c.mediaId.platform,
          nativeId: c.mediaId.nativeId,
          volume: 'other',
        ),
        eventId: c.eventId,
        revision: c.revision,
        decision: c.decision,
      );
      expect(
        await write(wrong),
        isA<Failed<DecisionReceipt>>().having(
          (e) => e.failure,
          'failure',
          Failure.invalidCursor,
        ),
      );
      expect(await f.count('decision_event'), 0);
    },
  );

  test('missing media and revoked access never write', () async {
    final c = f.command(await f.start());
    f.gallery.missing = true;
    expect(await write(c), isA<Failed<DecisionReceipt>>());
    expect(
      await f.repository.record(c, isCurrent: () => false),
      isA<Failed<DecisionReceipt>>(),
    );
    expect(await f.count('decision_event'), 0);
  });

  test('late resolve after revocation cannot write', () async {
    final c = f.command(await f.start());
    final pending = Completer<Result<MediaRef?>>();
    final started = Completer<void>();
    f.gallery.onResolve = (_) {
      started.complete();
      return pending.future;
    };
    var allowed = true;
    final writing = f.repository.record(c, isCurrent: () => allowed);
    await started.future;
    allowed = false;
    pending.complete(Success(MediaRef(id: c.mediaId, isFavorite: false)));
    expect(await writing, isA<Failed<DecisionReceipt>>());
    expect(await f.count('decision_event'), 0);
  });

  for (final table in ['session_item', 'cleaning_session']) {
    test(
      'failure updating $table rolls back event, decision and cursor',
      () async {
        final c = f.command(await f.start());
        await f.db.customStatement(
          'CREATE TEMP TRIGGER fixture_abort BEFORE UPDATE ON $table '
          "BEGIN SELECT RAISE(ABORT, 'synthetic failure'); END",
        );
        expect(
          await write(c),
          isA<Failed<DecisionReceipt>>().having(
            (e) => e.failure,
            'failure',
            Failure.storageUnavailable,
          ),
        );
        expect(await f.count('decision_event'), 0);
        expect(
          (await f.db.select(f.db.sessionItems).get()).every(
            (e) => e.decision == null,
          ),
          isTrue,
        );
        final p = await f.position();
        expect(p.session.revision, 0);
        expect(p.session.cursor, 0);
        await f.db.customStatement('DROP TRIGGER fixture_abort');
        expect(await write(c), isA<Success<DecisionReceipt>>());
        expect(await f.count('decision_event'), 1);
      },
    );
  }

  test('unfinished operation blocks decisions without native calls', () async {
    final c = f.command(await f.start());
    await f.db.customStatement(
      "INSERT INTO trash_operation (id, session_id, state, requested_at) "
      "VALUES ('fixture-operation', ?, 'requested', 0)",
      [c.sessionId],
    );
    expect(
      await write(c),
      isA<Failed<DecisionReceipt>>().having(
        (e) => e.failure,
        'failure',
        Failure.busy,
      ),
    );
    expect(await f.count('decision_event'), 0);
  });

  test('preexisting canonical parent ID is used without replacing it', () async {
    await f.db.customStatement(
      "INSERT INTO media_ref (id, platform, native_id, volume, last_seen_at) "
      "VALUES ('fixture-canonical-parent', 'android', '900000', 'external', 0)",
    );
    final c = f.command(await f.start());
    expect(await write(c), isA<Success<DecisionReceipt>>());
    expect(
      (await f.db.select(f.db.decisionEvents).get()).single.mediaId,
      'fixture-canonical-parent',
    );
  });

  test(
    'permission fence after session update rolls back every preceding write',
    () async {
      await f.close();
      final fence = RevokeBeforeDecisionCommit();
      f = DecisionFixture(
        executor: NativeDatabase.memory().interceptWith(fence),
      );
      final c = f.command(await f.start());
      fence.armed = true;
      expect(
        await f.repository.record(c, isCurrent: () => !fence.revoked),
        isA<Failed<DecisionReceipt>>().having(
          (e) => e.failure,
          'failure',
          Failure.galleryUnavailable,
        ),
      );
      expect(fence.revoked, isTrue);
      expect(await f.count('decision_event'), 0);
      expect(
        (await f.db.select(f.db.sessionItems).get()).every(
          (e) => e.decision == null,
        ),
        isTrue,
      );
      expect((await f.position()).session.revision, 0);
      expect((await f.position()).session.cursor, 0);
    },
  );

  test('lost commit acknowledgement replays without writing twice', () async {
    await f.close();
    final interceptor = LostDecisionAcknowledgement();
    f = DecisionFixture(
      executor: NativeDatabase.memory().interceptWith(interceptor),
    );
    final c = f.command(await f.start());
    f.gallery.onResolve = (id) async {
      interceptor.armed = true;
      return Success(MediaRef(id: id, isFavorite: false));
    };
    expect(
      await write(c),
      isA<Failed<DecisionReceipt>>().having(
        (e) => e.failure,
        'failure',
        Failure.storageUnavailable,
      ),
    );
    expect(await f.count('decision_event'), 1);
    final calls = f.gallery.resolves;
    expect(await write(c), isA<Success<DecisionReceipt>>());
    expect(f.gallery.resolves, calls);
    expect(await f.count('decision_event'), 1);
    expect((await f.position()).session.revision, 1);
  });

  test('receipt remains idempotent after SQLite close/reopen', () async {
    final directory = await Directory.systemTemp.createTemp('eng16-fixture-');
    final file = File('${directory.path}/fixture.sqlite');
    await f.close();
    var fileFixture = DecisionFixture(executor: NativeDatabase(file));
    try {
      final c = fileFixture.command(await fileFixture.start());
      expect(
        await fileFixture.repository.record(c, isCurrent: () => true),
        isA<Success<DecisionReceipt>>(),
      );
      await fileFixture.close();
      fileFixture = DecisionFixture(executor: NativeDatabase(file));
      expect(
        await fileFixture.repository.record(c, isCurrent: () => false),
        isA<Success<DecisionReceipt>>(),
      );
      expect(await fileFixture.count('decision_event'), 1);
      expect((await fileFixture.position()).session.revision, 1);
    } finally {
      await fileFixture.close();
      // Only the explicitly created temporary fixture directory is removed.
      expect(
        directory.absolute.path.toLowerCase().startsWith(
          Directory.systemTemp.absolute.path.toLowerCase(),
        ),
        isTrue,
      );
      await directory.delete(recursive: true);
    }
  });
}

class LostDecisionAcknowledgement extends QueryInterceptor {
  bool armed = false;
  @override
  Future<void> commitTransaction(TransactionExecutor inner) async {
    await inner.send();
    if (armed) {
      armed = false;
      throw StateError('Synthetic lost commit acknowledgement');
    }
  }
}

class RevokeBeforeDecisionCommit extends QueryInterceptor {
  bool armed = false, revoked = false;
  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    final changed = await executor.runUpdate(statement, args);
    if (armed && statement.contains('UPDATE "cleaning_session"')) {
      revoked = true;
    }
    return changed;
  }
}
