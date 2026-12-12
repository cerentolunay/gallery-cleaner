import 'dart:io';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_undo_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/undo_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'decision_repository_test.dart'
    show LostDecisionAcknowledgement, RevokeBeforeDecisionCommit;
import 'support/review_fixture.dart';

void main() {
  late ReviewFixture f;
  setUp(() => f = ReviewFixture());
  tearDown(() => f.close());

  test('a revoked read scope stops the rest of a metadata page', () async {
    await f.startReview();
    var current = true;
    final before = f.gallery.resolves;
    f.gallery.onResolve = (id) async {
      current = false;
      return Success(MediaRef(id: id, isFavorite: false));
    };
    expect(
      await f.controller.load((
        sessionId: 'decision-fixture-session',
        after: -1,
        revision: null,
      ), isCurrent: () => current),
      isA<Failed<ReviewPage>>(),
    );
    expect(f.gallery.resolves - before, 1);
    expect((await f.page()).summary.count, 3);
  });

  test(
    '103 candidates page in bounded windows and clear in one transaction',
    () async {
      await f.startReview();
      await f.db.transaction(() async {
        for (var i = 3; i < 103; i++) {
          await f.db.customStatement(
            'INSERT INTO media_ref (id,platform,native_id,volume,favorite,last_seen_at) VALUES (?,\'android\',?,\'external_primary\',0,0)',
            ['synthetic-extra-$i', 'synthetic-extra-$i'],
          );
          await f.db.customStatement(
            "INSERT INTO session_item (session_id,media_id,ordinal,decision) VALUES ('decision-fixture-session',?,?,'candidate')",
            ['synthetic-extra-$i', i],
          );
        }
      });
      final first = await f.page();
      expect(first.items.length, 50);
      expect(first.summary.count, 103);
      final second = await f.page(after: first.items.last.ordinal, revision: 3);
      final last = await f.page(after: second.items.last.ordinal, revision: 3);
      expect(second.items.length, 50);
      expect(last.items.length, 3);
      expect(last.hasMore, isFalse);
      expect(
        {
          ...first.items.map((i) => i.ordinal),
          ...second.items.map((i) => i.ordinal),
          ...last.items.map((i) => i.ordinal),
        }.length,
        103,
      );
      final result = await f.edit(f.controller.command(first.summary));
      expect((result as Success<ReviewReceipt>).value.changed, 103);
      expect(await f.count('decision_event'), 106);
      expect((await f.page()).summary.count, 0);
      expect((await f.position()).session.revision, 4);
    },
  );

  test('unfinished operation in another session blocks review globally', () async {
    await f.startReview();
    await f.db.customStatement(
      "INSERT INTO cleaning_session (id,status,filter_json,created_at,updated_at,cursor,revision) SELECT 'other-fixture',status,filter_json,created_at,updated_at,cursor,revision FROM cleaning_session LIMIT 1",
    );
    await f.db.customStatement(
      "INSERT INTO trash_operation (id,session_id,state,requested_at) VALUES ('other-op','other-fixture','requested',0)",
    );
    expect((await f.page()).summary.editable, isFalse);
    expect(
      await f.edit(f.controller.command((await f.page()).summary)),
      isA<Failed<ReviewReceipt>>(),
    );
    await f.db.customStatement(
      "UPDATE trash_operation SET state='success',finished_at=1",
    );
    expect((await f.page()).summary.editable, isTrue);
    expect(
      await f.edit(f.controller.command((await f.page()).summary)),
      isA<Success<ReviewReceipt>>(),
    );
  });

  test(
    'candidate-only pages use one DB summary and bounded stable ordinals',
    () async {
      await f.startReview();
      final first = await f.page(limit: 1);
      expect(first.summary.count, 3);
      expect(first.summary.knownBytes, 300);
      expect(first.summary.unknownSizes, 1);
      expect(first.items.length, 1);
      expect(first.hasMore, isTrue);
      final next = await f.page(
        after: first.items.last.ordinal,
        revision: 3,
        limit: 1,
      );
      expect(next.items.single.ordinal, 1);
      final last = await f.page(
        after: next.items.last.ordinal,
        revision: 3,
        limit: 1,
      );
      expect(last.items.single.ordinal, 2);
      expect(last.hasMore, isFalse);
      expect(await f.count('trash_operation'), 0);
    },
  );

  test(
    'page cap, stale revision, invalid cursor and non-REVIEW are rejected',
    () async {
      await f.startReview();
      for (final request in [
        (sessionId: 'decision-fixture-session', after: -2, revision: null),
        (sessionId: 'decision-fixture-session', after: 0, revision: 2),
        (sessionId: 'missing', after: -1, revision: null),
      ]) {
        expect(await f.review.page(request), isA<Failed<ReviewPage>>());
      }
      expect(
        await f.review.page((
          sessionId: 'decision-fixture-session',
          after: -1,
          revision: null,
        ), limit: 51),
        isA<Failed>(),
      );
      await f.db.customStatement("UPDATE cleaning_session SET status='active'");
      expect(
        await f.review.page((
          sessionId: 'decision-fixture-session',
          after: -1,
          revision: null,
        )),
        isA<Failed>(),
      );
    },
  );

  test(
    'single remove changes only that decision and keeps cursor and REVIEW',
    () async {
      await f.startReview();
      final page = await f.page();
      final item = page.items[1];
      final command = f.controller.command(
        page.summary,
        mediaId: item.stored.id,
      );
      expect(await f.edit(command), isA<Success<ReviewReceipt>>());
      final after = await f.page();
      expect(after.summary.count, 2);
      expect(after.summary.knownBytes, 100);
      expect(after.items.map((i) => i.ordinal), [0, 2]);
      final position = await f.position();
      expect(position.session.cursor, isNull);
      expect(position.session.status, CleaningSessionStatus.review);
      expect(position.session.revision, 4);
      final events = await f.db.select(f.db.decisionEvents).get();
      expect(events.length, 4);
      expect(events.last.previousDecision, 'candidate');
      expect(events.last.newDecision, 'keep');
      expect(events.last.undoTarget, isNull);
    },
  );

  test(
    'clear all is atomic and replay does not add events after revocation',
    () async {
      await f.startReview();
      final c = f.controller.command((await f.page()).summary);
      final both = await Future.wait([f.edit(c), f.edit(c)]);
      expect(both, everyElement(isA<Success<ReviewReceipt>>()));
      expect((await f.page()).summary.count, 0);
      expect(await f.count('decision_event'), 6);
      expect((await f.position()).session.revision, 4);
      expect(
        await f.review.edit(c, isCurrent: () => false),
        isA<Success<ReviewReceipt>>(),
      );
      expect(await f.count('decision_event'), 6);
      expect(
        await f.db.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    },
  );

  test(
    'event root cannot change target or switch single/all payload',
    () async {
      await f.startReview();
      final page = await f.page();
      final c = f.controller.command(
        page.summary,
        mediaId: page.items.first.stored.id,
      );
      await f.edit(c);
      for (final id in [null, page.items.last.stored.id]) {
        expect(
          await f.edit(
            ReviewCommand(
              sessionId: c.sessionId,
              eventId: c.eventId,
              revision: c.revision,
              mediaId: id,
            ),
          ),
          isA<Failed<ReviewReceipt>>().having(
            (r) => r.failure,
            'failure',
            Failure.eventConflict,
          ),
        );
      }
      expect(
        await f.edit(
          ReviewCommand(
            sessionId: c.sessionId,
            eventId: c.eventId,
            revision: c.revision + 1,
            mediaId: c.mediaId,
          ),
        ),
        isA<Failed<ReviewReceipt>>(),
      );
      expect(await f.count('decision_event'), 4);
    },
  );

  test(
    'different concurrent commands cannot overwrite the same revision',
    () async {
      await f.startReview();
      final page = await f.page();
      final a = f.controller.command(page.summary);
      final b = ReviewCommand(
        sessionId: a.sessionId,
        eventId: 'r1:3:${'b' * 32}',
        revision: 3,
        mediaId: page.items.first.stored.id,
      );
      final results = await Future.wait([f.edit(a), f.edit(b)]);
      expect(results.whereType<Success<ReviewReceipt>>().length, 1);
      expect((await f.position()).session.revision, 4);
    },
  );

  test(
    'removed candidates never reach the immutable preview snapshot',
    () async {
      await f.startReview();
      final page = await f.page();
      final excluded = page.items.first.stored.id;
      await f.edit(f.controller.command(page.summary, mediaId: excluded));
      final summary = (await f.page()).summary;
      f.gallery.onResolve = (id) async => Success(
        MediaRef(
          id: id,
          isFavorite: false,
          bytes: id == page.items[1].stored.id ? 250 : null,
        ),
      );
      final result = await f.controller.prepare(summary, isCurrent: () => true);
      expect(result, isA<Success<ReviewSnapshot>>());
      final snapshot = f.gateway.snapshots.single;
      expect(snapshot.media, hasLength(2));
      expect(snapshot.media, isNot(contains(excluded)));
      expect(snapshot.knownBytes, 250);
      expect(snapshot.unknownSizes, 1);
      expect(() => snapshot.media.clear(), throwsUnsupportedError);
      expect(await f.count('trash_operation'), 0);
    },
  );

  test(
    'empty review never calls a gateway or claims zero unknown bytes',
    () async {
      await f.startReview();
      await f.edit(f.controller.command((await f.page()).summary));
      expect(
        await f.controller.prepare(
          (await f.page()).summary,
          isCurrent: () => true,
        ),
        isA<Failed<ReviewSnapshot>>().having(
          (r) => r.failure,
          'failure',
          Failure.emptySelection,
        ),
      );
      expect(f.gateway.snapshots, isEmpty);
      expect((await f.page()).summary.unknownSizes, 0);
    },
  );

  for (final favorite in [true, null]) {
    test(
      'fresh favorite=$favorite blocks preview without modifying choices',
      () async {
        await f.startReview();
        f.gallery.favorite = favorite;
        expect(
          await f.controller.prepare(
            (await f.page()).summary,
            isCurrent: () => true,
          ),
          isA<Failed<ReviewSnapshot>>().having(
            (r) => r.failure,
            'failure',
            Failure.favoriteProtected,
          ),
        );
        expect(f.gateway.snapshots, isEmpty);
        expect((await f.page()).summary.count, 3);
      },
    );
  }

  test('missing media and revocation during resolve fail closed', () async {
    await f.startReview();
    final summary = (await f.page()).summary;
    f.gallery.missing = true;
    expect(
      await f.controller.prepare(summary, isCurrent: () => true),
      isA<Failed<ReviewSnapshot>>(),
    );
    var current = true;
    f.gallery.onResolve = (id) async {
      current = false;
      return Success(MediaRef(id: id, isFavorite: false));
    };
    expect(
      await f.controller.prepare(summary, isCurrent: () => current),
      isA<Failed<ReviewSnapshot>>(),
    );
    expect(f.gateway.snapshots, isEmpty);
  });

  test(
    'a revision change during preparation cannot preview a stale set',
    () async {
      await f.startReview();
      final page = await f.page();
      var changed = false;
      f.gallery.onResolve = (id) async {
        if (!changed) {
          changed = true;
          await f.edit(
            f.controller.command(
              page.summary,
              mediaId: page.items.last.stored.id,
            ),
          );
        }
        return Success(MediaRef(id: id, isFavorite: false));
      };
      expect(
        await f.controller.prepare(page.summary, isCurrent: () => true),
        isA<Failed<ReviewSnapshot>>().having(
          (r) => r.failure,
          'failure',
          Failure.staleRevision,
        ),
      );
      expect(f.gateway.snapshots, isEmpty);
    },
  );

  for (final finished in [false, true]) {
    test(
      'native history finished=$finished disables edits and confirmation',
      () async {
        await f.startReview();
        final c = f.controller.command((await f.page()).summary);
        await f.db.customStatement(
          'INSERT INTO trash_operation (id,session_id,state,requested_at,finished_at) VALUES (?,?,?,0,?)',
          [
            'fixture-op',
            c.sessionId,
            finished ? 'success' : 'requested',
            finished ? 1 : null,
          ],
        );
        expect((await f.page()).summary.editable, isFalse);
        expect(
          await f.edit(c),
          isA<Failed<ReviewReceipt>>().having(
            (r) => r.failure,
            'failure',
            Failure.busy,
          ),
        );
        expect(
          await f.controller.prepare(
            (await f.page()).summary,
            isCurrent: () => true,
          ),
          isA<Failed<ReviewSnapshot>>(),
        );
        expect(f.gateway.snapshots, isEmpty);
      },
    );
  }

  for (final table in ['session_item', 'cleaning_session']) {
    test('$table failure rolls back every row of a bulk clear', () async {
      await f.startReview();
      final c = f.controller.command((await f.page()).summary);
      await f.db.customStatement(
        'CREATE TEMP TRIGGER fixture_abort BEFORE UPDATE ON $table '
        '${table == 'session_item' ? 'WHEN OLD.ordinal=1 ' : ''}'
        "BEGIN SELECT RAISE(ABORT,'synthetic failure'); END",
      );
      expect(await f.edit(c), isA<Failed<ReviewReceipt>>());
      expect((await f.page()).summary.count, 3);
      expect(await f.count('decision_event'), 3);
      expect((await f.position()).session.revision, 3);
      await f.db.customStatement('DROP TRIGGER fixture_abort');
      expect(await f.edit(c), isA<Success<ReviewReceipt>>());
      expect(await f.count('decision_event'), 6);
    });
  }

  test('final commit fence rolls back bulk events and item choices', () async {
    await f.close();
    final fence = RevokeBeforeDecisionCommit();
    f = ReviewFixture(executor: NativeDatabase.memory().interceptWith(fence));
    await f.startReview();
    final c = f.controller.command((await f.page()).summary);
    fence.armed = true;
    expect(
      await f.review.edit(c, isCurrent: () => !fence.revoked),
      isA<Failed<ReviewReceipt>>(),
    );
    expect(fence.revoked, isTrue);
    expect((await f.page()).summary.count, 3);
    expect(await f.count('decision_event'), 3);
    expect((await f.position()).session.revision, 3);
  });

  test('lost commit acknowledgement retries the single durable bulk', () async {
    await f.close();
    final ack = LostReviewAcknowledgement();
    f = ReviewFixture(executor: NativeDatabase.memory().interceptWith(ack));
    await f.startReview();
    final c = f.controller.command((await f.page()).summary);
    ack.inject = true;
    expect(await f.edit(c), isA<Failed<ReviewReceipt>>());
    expect((await f.page()).summary.count, 0);
    expect(await f.count('decision_event'), 6);
    ack.inject = false;
    expect(await f.edit(c), isA<Success<ReviewReceipt>>());
    expect(await f.count('decision_event'), 6);
  });

  test(
    'undo of review edits stays in review; undo of swipe restores the card',
    () async {
      await f.startReview();
      await f.edit(f.controller.command((await f.page()).summary));
      final undo = DriftUndoRepository(
        database: f.db,
        gallery: f.gallery,
        clock: f.clock,
      );
      for (var i = 0; i < 4; i++) {
        final target =
            (await undo.latest('decision-fixture-session')
                    as Success<UndoTarget?>)
                .value!;
        final c = UndoCommand(
          sessionId: target.sessionId,
          targetEventId: target.eventId,
          revision: target.revision,
          eventId:
              'u1:${target.revision}:${(i + 1).toRadixString(16).padLeft(32, '0')}',
        );
        expect(
          await undo.undo(c, isCurrent: () => true),
          isA<Success<UndoReceipt>>(),
        );
        final position = await f.position();
        if (i < 3) {
          expect(position.session.status, CleaningSessionStatus.review);
          expect(position.session.cursor, isNull);
        } else {
          expect(position.session.status, CleaningSessionStatus.active);
          expect(position.session.cursor, 2);
        }
      }
    },
  );

  test('review receipt and choices survive file close/reopen', () async {
    await f.close();
    final parent = Directory.systemTemp.absolute;
    final directory = await parent.createTemp('eng18-fixture-');
    f = ReviewFixture(
      executor: NativeDatabase(File('${directory.path}/fixture.sqlite')),
    );
    try {
      await f.startReview();
      final c = f.controller.command((await f.page()).summary);
      await f.edit(c);
      await f.close();
      f = ReviewFixture(
        executor: NativeDatabase(File('${directory.path}/fixture.sqlite')),
      );
      expect(await f.edit(c), isA<Success<ReviewReceipt>>());
      expect(await f.count('decision_event'), 6);
      expect((await f.page()).summary.count, 0);
    } finally {
      await f.close();
      if (!directory.absolute.path.startsWith(
        '${parent.path}${Platform.pathSeparator}',
      )) {
        throw StateError('Unsafe fixture cleanup');
      }
      await directory.delete(recursive: true);
    }
  });
}

class LostReviewAcknowledgement extends LostDecisionAcknowledgement {
  bool inject = false;
  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    final id = await executor.runInsert(statement, args);
    if (inject && statement.contains('"decision_event"')) armed = true;
    return id;
  }
}
