import 'dart:async';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_undo_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/cleaning/domain/undo_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'support/decision_fixture.dart';
import 'decision_repository_test.dart'
    show LostDecisionAcknowledgement, RevokeBeforeDecisionCommit;

const reviewFixtureId = 'decision-fixture-session';
DriftReviewRepository reviewRepository(DecisionFixture f) =>
    DriftReviewRepository(database: f.db, gallery: f.gallery, clock: f.clock);
Future<void> seedReview(DecisionFixture f, {int count = 3}) async {
  await f.start();
  for (var i = 0; i < 3; i++) {
    final position = await f.position();
    final result = await f.repository.record(
      f.command(position, nonce: i + 1, decision: SwipeDecision.candidate),
      isCurrent: () => true,
    );
    expect(result, isA<Success>());
  }
  // Additional rows are synthetic metadata only, not device gallery fixtures.
  for (var i = 3; i < count; i++) {
    await f.db.customStatement(
      'INSERT INTO media_ref (id, platform, native_id, volume, favorite, last_seen_at) VALUES (?, ?, ?, ?, ?, ?)',
      ['synthetic-$i', 'android', 'synthetic-$i', 'external', 0, 0],
    );
    await f.db.customStatement(
      'INSERT INTO session_item (session_id, media_id, ordinal, decision) VALUES (?, ?, ?, ?)',
      [reviewFixtureId, 'synthetic-$i', i, 'candidate'],
    );
  }
}

Future<ReviewPage> firstReview(DecisionFixture f) async =>
    (await reviewRepository(
              f,
            ).page((sessionId: reviewFixtureId, after: null, revision: null))
            as Success<ReviewPage>)
        .value;
ReviewCommand reviewCommand(
  ReviewPage page, {
  bool clear = false,
  int index = 0,
  int nonce = 1,
}) => ReviewCommand(
  sessionId: page.sessionId,
  revision: page.revision,
  eventId: 'r1:${page.revision}:${nonce.toRadixString(16).padLeft(32, '0')}',
  edit: clear ? ReviewEdit.clear : ReviewEdit.remove,
  mediaId: clear ? null : page.items[index].media.id,
);

void main() {
  late DecisionFixture f;
  setUp(() => f = DecisionFixture());
  tearDown(() => f.close());
  Future<Result<ReviewReceipt>> edit(ReviewCommand c) =>
      reviewRepository(f).edit(c, isCurrent: () => true);
  Future<Result<ReviewSelection>> prepare(int revision) => reviewRepository(
    f,
  ).prepare(reviewFixtureId, revision, isCurrent: () => true);

  test(
    'DB summary counts candidates only; NULL size differs from zero',
    () async {
      await seedReview(f);
      await f.db.customStatement('UPDATE media_ref SET bytes = NULL');
      await f.db.customStatement(
        'UPDATE media_ref SET bytes = 0 WHERE native_id = ?',
        [(await firstReview(f)).items[0].media.id.nativeId],
      );
      await f.db.customStatement(
        'UPDATE media_ref SET bytes = 1024 WHERE native_id = ?',
        [(await firstReview(f)).items[1].media.id.nativeId],
      );
      var page = await firstReview(f);
      expect((page.count, page.knownBytes, page.unknownSizes), (3, 1024, 1));
      expect(
        await edit(reviewCommand(page, index: 1)),
        isA<Success<ReviewReceipt>>(),
      );
      page = await firstReview(f);
      expect((page.count, page.knownBytes, page.unknownSizes), (2, 0, 1));
      expect(page.items.map((e) => e.ordinal), [0, 2]);
      expect(await f.count('trash_operation'), 0);
    },
  );

  test(
    'keyset pages bounded to 50 with no overlaps; stale revision rejected',
    () async {
      await seedReview(f, count: 123);
      var page = await firstReview(f);
      final ordinals = <int>[];
      do {
        expect(page.items.length, lessThanOrEqualTo(50));
        expect(page.count, 123);
        ordinals.addAll(page.items.map((e) => e.ordinal));
        if (page.nextAfter == null) break;
        page =
            (await reviewRepository(f).page((
                      sessionId: reviewFixtureId,
                      after: page.nextAfter,
                      revision: page.revision,
                    ))
                    as Success<ReviewPage>)
                .value;
      } while (true);
      expect(ordinals, List.generate(123, (i) => i));
      final first = await firstReview(f);
      await edit(reviewCommand(first));
      expect(
        await reviewRepository(f).page((
          sessionId: reviewFixtureId,
          after: first.nextAfter,
          revision: first.revision,
        )),
        isA<Failed<ReviewPage>>().having(
          (e) => e.failure,
          'failure',
          Failure.staleRevision,
        ),
      );
    },
  );

  test(
    'remove and clear append auditable decisions with one revision per command',
    () async {
      await seedReview(f, count: 123);
      final page = await firstReview(f);
      final command = reviewCommand(page, clear: true);
      expect(
        (await edit(command) as Success<ReviewReceipt>).value.affected,
        123,
      );
      expect((await firstReview(f)).count, 0);
      expect((await f.position()).session.revision, page.revision + 1);
      final events = await f.db.select(f.db.decisionEvents).get();
      expect(events.length, 126);
      expect(
        events
            .skip(3)
            .every(
              (e) =>
                  e.previousDecision == 'candidate' &&
                  e.newDecision == 'keep' &&
                  e.undoTarget == null,
            ),
        isTrue,
      );
      expect(events.map((e) => e.sequence), List.generate(126, (i) => i));
      expect(
        (await prepare(page.revision + 1) as Success<ReviewSelection>)
            .value
            .items,
        isEmpty,
      );
      expect(
        await f.db.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    },
  );

  test('removed candidate never enters immutable prepared selection', () async {
    await seedReview(f);
    final page = await firstReview(f);
    final removed = page.items[1].media.id;
    await edit(reviewCommand(page, index: 1));
    final selection =
        (await prepare(page.revision + 1) as Success<ReviewSelection>).value;
    expect(
      selection.items.map((e) => e.id),
      page.items.where((e) => e.media.id != removed).map((e) => e.media.id),
    );
    expect(() => selection.items.clear(), throwsUnsupportedError);
    expect(await f.count('trash_operation'), 0);
  });

  test(
    'favorite true and unknown and missing excluded using fresh resolution',
    () async {
      await seedReview(f);
      final page = await firstReview(f);
      f.gallery.onResolve = (id) async => Success(
        id == page.items[2].media.id
            ? null
            : MediaRef(
                id: id,
                isFavorite: id == page.items[0].media.id ? true : null,
              ),
      );
      final selection =
          (await prepare(page.revision) as Success<ReviewSelection>).value;
      expect(selection.items, isEmpty);
      expect(selection.protectedCount, 2);
      expect(selection.missingCount, 1);
      expect((await firstReview(f)).count, 3);
    },
  );

  test(
    'permission fence after writes rolls back events, items and revision',
    () async {
      await f.close();
      final fence = RevokeBeforeDecisionCommit();
      f = DecisionFixture(
        executor: NativeDatabase.memory().interceptWith(fence),
      );
      await seedReview(f);
      final page = await firstReview(f);
      fence.armed = true;
      expect(
        await reviewRepository(f).edit(
          reviewCommand(page, clear: true),
          isCurrent: () => !fence.revoked,
        ),
        isA<Failed<ReviewReceipt>>().having(
          (e) => e.failure,
          'failure',
          Failure.galleryUnavailable,
        ),
      );
      expect(await f.count('decision_event'), 3);
      expect((await firstReview(f)).count, 3);
      expect((await f.position()).session.revision, page.revision);
    },
  );

  test('storage trigger failure rolls back entire multi-page clear', () async {
    await seedReview(f, count: 123);
    final page = await firstReview(f);
    await f.db.customStatement(
      "CREATE TEMP TRIGGER abort_review BEFORE UPDATE ON cleaning_session BEGIN SELECT RAISE(ABORT, 'synthetic'); END",
    );
    final command = reviewCommand(page, clear: true);
    expect(await edit(command), isA<Failed<ReviewReceipt>>());
    expect((await firstReview(f)).count, 123);
    expect(await f.count('decision_event'), 3);
    await f.db.customStatement('DROP TRIGGER abort_review');
    expect(await edit(command), isA<Success<ReviewReceipt>>());
    expect((await firstReview(f)).count, 0);
  });

  test(
    'lost acknowledgement retries same command without duplicate writes',
    () async {
      await f.close();
      final interceptor = LostDecisionAcknowledgement();
      f = DecisionFixture(
        executor: NativeDatabase.memory().interceptWith(interceptor),
      );
      await seedReview(f);
      final page = await firstReview(f);
      final command = reviewCommand(page, clear: true);
      interceptor.armed = true;
      expect(await edit(command), isA<Failed<ReviewReceipt>>());
      expect((await firstReview(f)).count, 0);
      expect(
        await reviewRepository(f).edit(command, isCurrent: () => false),
        isA<Success<ReviewReceipt>>(),
      );
      expect(await f.count('decision_event'), 6);
      expect((await f.position()).session.revision, 4);
    },
  );

  test(
    'same request cannot be reused for different target or edit kind',
    () async {
      await seedReview(f);
      final page = await firstReview(f);
      final c = reviewCommand(page);
      await edit(c);
      for (final changed in [
        ReviewCommand(
          sessionId: c.sessionId,
          revision: c.revision,
          eventId: c.eventId,
          edit: ReviewEdit.remove,
          mediaId: page.items[1].media.id,
        ),
        ReviewCommand(
          sessionId: c.sessionId,
          revision: c.revision,
          eventId: c.eventId,
          edit: ReviewEdit.clear,
        ),
      ]) {
        expect(
          await edit(changed),
          isA<Failed<ReviewReceipt>>().having(
            (e) => e.failure,
            'failure',
            Failure.eventConflict,
          ),
        );
      }
    },
  );

  test(
    'preparation aborts if candidates change while gallery resolves',
    () async {
      await seedReview(f);
      final page = await firstReview(f);
      final pending = Completer<Result<MediaRef?>>();
      f.gallery.onResolve = (_) => pending.future;
      final preparation = prepare(page.revision);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await edit(reviewCommand(page));
      pending.complete(
        Success(MediaRef(id: page.items[0].media.id, isFavorite: false)),
      );
      expect(await preparation, isA<Failed<ReviewSelection>>());
    },
  );

  test(
    'native operation history and global unresolved operation fence edits and preparation',
    () async {
      await seedReview(f);
      final page = await firstReview(f);
      await f.db.customStatement(
        "INSERT INTO trash_operation (id, session_id, state, requested_at, finished_at) VALUES ('synthetic-operation', ?, 'success', 0, 1)",
        [reviewFixtureId],
      );
      expect((await firstReview(f)).blocked, isTrue);
      expect(await edit(reviewCommand(page)), isA<Failed<ReviewReceipt>>());
      expect(await prepare(page.revision), isA<Failed<ReviewSelection>>());
    },
  );

  test(
    'review events and explicitly removed candidate cannot be undone back into selection',
    () async {
      await seedReview(f);
      final page = await firstReview(f);
      await edit(reviewCommand(page, index: 2));
      final undo = DriftUndoRepository(
        database: f.db,
        gallery: f.gallery,
        clock: f.clock,
      );
      final target =
          (await undo.latest(reviewFixtureId) as Success<UndoTarget?>).value!;
      expect(target.ordinal, 1);
      expect(
        await undo.undo(
          UndoCommand(
            sessionId: reviewFixtureId,
            targetEventId: target.eventId,
            revision: target.revision,
            eventId: 'u1:${target.revision}:${'a' * 32}',
          ),
          isCurrent: () => true,
        ),
        isA<Success<UndoReceipt>>(),
      );
      final rows = await f.db.select(f.db.sessionItems).get();
      expect(rows.map((e) => e.decision), ['candidate', null, 'keep']);
      expect((await f.position()).session.cursor, 1);
    },
  );

  test(
    'invalid status, stale command and empty selection fail without writes',
    () async {
      await f.start();
      expect(
        await reviewRepository(
          f,
        ).page((sessionId: reviewFixtureId, after: null, revision: null)),
        isA<Failed<ReviewPage>>(),
      );
      await f.sessions.transition(
        reviewFixtureId,
        SessionTransition.review,
        expectedRevision: 0,
      );
      final page = await firstReview(f);
      expect(page.count, 0);
      expect(
        await edit(reviewCommand(page, clear: true)),
        isA<Failed<ReviewReceipt>>(),
      );
      expect(await f.count('decision_event'), 0);
      expect(
        (await prepare(page.revision) as Success<ReviewSelection>).value.items,
        isEmpty,
      );
    },
  );
}
