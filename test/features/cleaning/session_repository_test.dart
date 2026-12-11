import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/clock.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/session_controller.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'package:gallery_cleaner/infrastructure/database/snapshot_staging_database.dart';

import 'support/session_test_gallery.dart';

void main() {
  test('no product rows become visible before the final source page', () async {
    final gallery = SessionTestGallery();
    final fixture = _fixture(gallery: gallery);
    final lastPage = Completer<Result<AssetPage>>();
    final waiting = Completer<void>();
    gallery.onPage = (_, cursor, limit, call) {
      if (call == 1) {
        expect(cursor, isNull);
        return Success(
          AssetPage(
            items: [sessionFixturePhoto(0), sessionFixturePhoto(1)],
            nextCursor: sessionFixturePhoto(1).id,
          ),
        );
      }
      expect(cursor, sessionFixturePhoto(1).id);
      waiting.complete();
      return lastPage.future;
    };

    final starting = fixture.repository.start(GalleryFilter());
    addTearDown(() async {
      if (!lastPage.isCompleted) {
        lastPage.complete(const Failed(Failure.cancelled));
      }
      await starting;
    });
    await waiting.future;
    await _expectNoProductSnapshot(fixture.database);
    expect(await _count(fixture.staging, 'snapshot_staging_item'), 2);

    lastPage.complete(Success(AssetPage(items: [sessionFixturePhoto(2)])));
    final session = _value(await starting);
    expect(session.status, CleaningSessionStatus.active);
    expect(session.cursor, 0);
    expect(session.revision, 0);
    expect(await _count(fixture.database, 'cleaning_session'), 1);
    expect(await _count(fixture.database, 'session_item'), 3);
    expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
    expect(gallery.forbiddenCalls, 0);
  });

  test(
    'snapshot deduplicates and globally orders dates, ties and unknown dates',
    () async {
      final gallery = SessionTestGallery();
      final fixture = _fixture(gallery: gallery);
      final newest = DateTime.utc(2026, 12, 9);
      final middle = DateTime.utc(2026, 12, 8);
      final oldest = DateTime.utc(2026, 12, 7);
      final first = sessionFixturePhoto(1, capturedAt: newest);
      final duplicate = sessionFixturePhoto(3, capturedAt: oldest);
      gallery.pages.addAll([
        Success(
          AssetPage(
            items: [
              duplicate,
              sessionFixturePhoto(2, capturedAt: newest),
              sessionFixturePhoto(9, unknownDate: true),
              first,
            ],
            nextCursor: first.id,
          ),
        ),
        Success(
          AssetPage(
            items: [
              duplicate,
              sessionFixturePhoto(8, unknownDate: true),
              sessionFixturePhoto(7, capturedAt: middle),
            ],
          ),
        ),
      ]);
      await fixture.database.customStatement(
        'INSERT INTO media_ref (id,platform,native_id,volume,last_seen_at) '
        'VALUES (?, ?, ?, ?, ?)',
        [
          'fixture-existing-canonical-id',
          'android',
          first.id.nativeId,
          first.id.volume,
          sessionFixtureTime.millisecondsSinceEpoch,
        ],
      );
      final progress = <int>[];

      final session = _value(
        await fixture.repository.start(
          GalleryFilter(),
          onProgress: progress.add,
        ),
      );
      final rows = await fixture.database
          .customSelect(
            'SELECT item.ordinal, item.media_id, item.decision, media.native_id '
            'FROM session_item AS item '
            'JOIN media_ref AS media ON media.id=item.media_id '
            'ORDER BY item.ordinal',
          )
          .get();
      expect(rows.map((row) => row.read<int>('ordinal')), [0, 1, 2, 3, 4, 5]);
      expect(rows.map((row) => row.read<String>('native_id')), [
        '900001',
        '900002',
        '900007',
        '900003',
        '900008',
        '900009',
      ]);
      expect(
        rows.first.read<String>('media_id'),
        'fixture-existing-canonical-id',
      );
      expect(
        rows.map((row) => row.readNullable<String>('decision')),
        everyElement(isNull),
      );
      expect(await _count(fixture.database, 'media_ref'), 6);
      expect(progress, isNotEmpty);
      expect(progress.last, 6);
      expect(progress, orderedEquals([...progress]..sort()));
      final position = _value(await fixture.repository.position(session.id))!;
      expect(position.total, 6);
      expect(position.ordinal, 0);
      expect(position.current!.id, first.id);
    },
  );

  test(
    'late source failure drops preparation and permits a fresh explicit attempt',
    () async {
      final gallery = SessionTestGallery();
      final fixture = _fixture(gallery: gallery);
      gallery.pages.addAll([
        Success(
          AssetPage(
            items: [sessionFixturePhoto(0)],
            nextCursor: sessionFixturePhoto(0).id,
          ),
        ),
        const Failed(Failure.galleryUnavailable),
      ]);

      _expectFailure(
        await fixture.repository.start(GalleryFilter()),
        Failure.galleryUnavailable,
      );
      expect(gallery.pageCalls, 2);
      await _expectNoProductSnapshot(fixture.database);
      expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);

      final session = _value(await fixture.repository.start(GalleryFilter()));
      expect(session.status, CleaningSessionStatus.active);
      expect(await _count(fixture.database, 'session_item'), 3);
      expect(gallery.pageCalls, 3);
    },
  );

  test(
    'source exception becomes a typed failure without automatic retry',
    () async {
      final gallery = SessionTestGallery()
        ..onPage = (_, _, _, _) => throw StateError('Synthetic source failure');
      final fixture = _fixture(gallery: gallery);

      _expectFailure(
        await fixture.repository.start(GalleryFilter()),
        Failure.galleryUnavailable,
      );
      expect(gallery.pageCalls, 1);
      await _expectNoProductSnapshot(fixture.database);
      expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
    },
  );

  test('empty source creates no active session', () async {
    final fixture = _fixture(gallery: SessionTestGallery(count: 0));
    _expectFailure(
      await fixture.repository.start(GalleryFilter()),
      Failure.emptySelection,
    );
    await _expectNoProductSnapshot(fixture.database);
    expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
  });

  test('cancelled token prevents the first gallery read', () async {
    final fixture = _fixture();
    final cancellation = SnapshotCancellation()..cancel();
    _expectFailure(
      await fixture.repository.start(
        GalleryFilter(),
        cancellation: cancellation,
      ),
      Failure.cancelled,
    );
    expect(fixture.gallery.pageCalls, 0);
    await _expectNoProductSnapshot(fixture.database);
  });

  test(
    'cancellation while a page is pending discards its late result',
    () async {
      final gallery = SessionTestGallery();
      final fixture = _fixture(gallery: gallery);
      final waiting = Completer<void>();
      final page = Completer<Result<AssetPage>>();
      gallery.onPage = (_, _, _, call) {
        if (call == 1) {
          return Success(
            AssetPage(
              items: [sessionFixturePhoto(0)],
              nextCursor: sessionFixturePhoto(0).id,
            ),
          );
        }
        waiting.complete();
        return page.future;
      };
      final cancellation = SnapshotCancellation();
      final starting = fixture.repository.start(
        GalleryFilter(),
        cancellation: cancellation,
      );
      addTearDown(() async {
        if (!page.isCompleted) page.complete(const Failed(Failure.cancelled));
        await starting;
      });
      await waiting.future;
      cancellation.cancel();
      page.complete(Success(AssetPage(items: [sessionFixturePhoto(1)])));

      _expectFailure(await starting, Failure.cancelled);
      await _expectNoProductSnapshot(fixture.database);
      expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
      expect(gallery.pageCalls, 2);
    },
  );

  test(
    'cancellation after final preparation prevents product commit',
    () async {
      final fixture = _fixture();
      final cancellation = SnapshotCancellation();
      _expectFailure(
        await fixture.repository.start(
          GalleryFilter(),
          cancellation: cancellation,
          onProgress: (_) => cancellation.cancel(),
        ),
        Failure.cancelled,
      );
      await _expectNoProductSnapshot(fixture.database);
      expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
    },
  );

  test(
    'a committed snapshot wins cancellation arriving after SQLite commit',
    () async {
      final cancellation = SnapshotCancellation();
      final interceptor = _AfterCommitCancellation(cancellation);
      final fixture = _fixture(
        executor: NativeDatabase.memory().interceptWith(interceptor),
      );
      // Opening/migration is not the snapshot's commit boundary.
      await fixture.database.customSelect('SELECT 1').getSingle();
      interceptor.armed = true;

      final session = _value(
        await fixture.repository.start(
          GalleryFilter(),
          cancellation: cancellation,
        ),
      );
      expect(interceptor.cancelledAfterCommit, isTrue);
      expect(cancellation.isCancelled, isTrue);
      expect(
        _value(await fixture.repository.load(session.id))!.status,
        CleaningSessionStatus.active,
      );
      expect(await _count(fixture.database, 'session_item'), 3);
      expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
    },
  );

  test(
    'product write failure rolls back the session and every copied reference',
    () async {
      final fixture = _fixture();
      await fixture.database.customStatement(
        'CREATE TEMP TRIGGER fixture_reject_snapshot '
        'BEFORE INSERT ON session_item WHEN NEW.ordinal=1 '
        "BEGIN SELECT RAISE(ABORT, 'Synthetic snapshot write failure'); END",
      );
      _expectFailure(
        await fixture.repository.start(GalleryFilter()),
        Failure.storageUnavailable,
      );
      await _expectNoProductSnapshot(fixture.database);
      expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);

      await fixture.database.customStatement(
        'DROP TRIGGER fixture_reject_snapshot',
      );
      expect(
        _value(await fixture.repository.start(GalleryFilter())).status,
        CleaningSessionStatus.active,
      );
    },
  );

  test(
    'shared staging lock rejects overlapping starts across rebuilt repositories',
    () async {
      final fixture = _fixture();
      final waiting = Completer<void>();
      final page = Completer<Result<AssetPage>>();
      fixture.gallery.onPage = (_, _, _, _) {
        waiting.complete();
        return page.future;
      };
      final starting = fixture.repository.start(GalleryFilter());
      addTearDown(() async {
        if (!page.isCompleted) page.complete(const Failed(Failure.cancelled));
        await starting;
      });
      await waiting.future;
      _expectFailure(
        await fixture.repository.start(GalleryFilter()),
        Failure.busy,
      );
      final rebuilt = fixture.createRepository();
      _expectFailure(await rebuilt.start(GalleryFilter()), Failure.busy);
      expect(fixture.gallery.pageCalls, 1);

      page.complete(Success(AssetPage(items: [sessionFixturePhoto(0)])));
      expect(_value(await starting).status, CleaningSessionStatus.active);
      expect(await _count(fixture.database, 'cleaning_session'), 1);
    },
  );

  for (final streamError in [false, true]) {
    test(
      'library ${streamError ? 'stream failure' : 'change'} invalidates pending preparation',
      () async {
        final fixture = _fixture();
        final waiting = Completer<void>();
        final page = Completer<Result<AssetPage>>();
        fixture.gallery.onPage = (_, _, _, _) {
          waiting.complete();
          return page.future;
        };
        final starting = fixture.repository.start(GalleryFilter());
        addTearDown(() async {
          if (!page.isCompleted) page.complete(const Failed(Failure.cancelled));
          await starting;
        });
        await waiting.future;
        if (streamError) {
          fixture.gallery.changes.addError(
            StateError('Synthetic library failure'),
          );
        } else {
          fixture.gallery.changes.add(null);
        }
        page.complete(Success(AssetPage(items: [sessionFixturePhoto(0)])));

        _expectFailure(await starting, Failure.galleryUnavailable);
        await _expectNoProductSnapshot(fixture.database);
        expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
        expect(fixture.gallery.pageCalls, 1);
      },
    );
  }

  test(
    'nonadjacent repeated source cursor fails without a retry loop',
    () async {
      final gallery = SessionTestGallery();
      final fixture = _fixture(gallery: gallery);
      gallery.pages.addAll([
        Success(
          AssetPage(
            items: [sessionFixturePhoto(0)],
            nextCursor: sessionFixturePhoto(0).id,
          ),
        ),
        Success(
          AssetPage(
            items: [sessionFixturePhoto(1)],
            nextCursor: sessionFixturePhoto(1).id,
          ),
        ),
        Success(
          AssetPage(
            items: [sessionFixturePhoto(2), sessionFixturePhoto(0)],
            nextCursor: sessionFixturePhoto(0).id,
          ),
        ),
      ]);

      _expectFailure(
        await fixture.repository.start(GalleryFilter()),
        Failure.invalidCursor,
      );
      expect(gallery.pageCalls, 3);
      await _expectNoProductSnapshot(fixture.database);
      expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
    },
  );

  for (final malformed in [
    'empty continuation',
    'missing cursor item',
    'oversized page',
  ]) {
    test(
      '$malformed is rejected instead of persisting a partial snapshot',
      () async {
        final gallery = SessionTestGallery();
        final fixture = _fixture(gallery: gallery);
        final page = switch (malformed) {
          'empty continuation' => AssetPage(
            items: const [],
            nextCursor: sessionFixturePhoto(0).id,
          ),
          'missing cursor item' => AssetPage(
            items: [sessionFixturePhoto(0)],
            nextCursor: sessionFixturePhoto(1).id,
          ),
          _ => AssetPage(
            items: [for (var i = 0; i < 51; i++) sessionFixturePhoto(i)],
          ),
        };
        gallery.pages.add(Success(page));
        _expectFailure(
          await fixture.repository.start(GalleryFilter()),
          Failure.invalidCursor,
        );
        expect(gallery.pageCalls, 1);
        await _expectNoProductSnapshot(fixture.database);
        expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
      },
    );
  }

  test(
    'abandoned staging metadata is replaced by the next complete snapshot',
    () async {
      final fixture = _fixture(gallery: SessionTestGallery(count: 1));
      await fixture.staging.customStatement(
        'INSERT INTO snapshot_staging_item '
        '(ordinal,platform,native_id,volume,captured_at) VALUES (?, ?, ?, ?, ?)',
        [0, 'android', '999999', 'external', 1],
      );

      final session = _value(await fixture.repository.start(GalleryFilter()));
      final position = _value(await fixture.repository.position(session.id))!;
      expect(position.total, 1);
      expect(position.current!.id, sessionFixturePhoto(0).id);
      expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
    },
  );

  test(
    'gallery additions leave the persisted snapshot and current item unchanged',
    () async {
      final fixture = _fixture();
      final session = _value(await fixture.repository.start(GalleryFilter()));
      fixture.gallery.count = 10;
      fixture.gallery.changes.add(null);

      final loaded = _value(await fixture.repository.load(session.id))!;
      final position = _value(await fixture.repository.position(session.id))!;
      expect(loaded.revision, session.revision);
      expect(position.total, 3);
      expect(position.current!.id, sessionFixturePhoto(0).id);
      expect(await _count(fixture.database, 'session_item'), 3);
      expect(fixture.gallery.pageCalls, 1);
      expect(fixture.gallery.forbiddenCalls, 0);
    },
  );

  test(
    'position reads exactly the persisted cursor ordinal without consulting gallery',
    () async {
      final fixture = _fixture();
      final session = _value(await fixture.repository.start(GalleryFilter()));
      await fixture.database.customStatement(
        'UPDATE cleaning_session SET cursor=2,revision=4 WHERE id=?',
        [session.id],
      );

      final position = _value(await fixture.repository.position(session.id))!;
      expect(position.session.cursor, 2);
      expect(position.session.revision, 4);
      expect(position.ordinal, 2);
      expect(position.current!.id, sessionFixturePhoto(2).id);
      expect(position.total, 3);
      expect(fixture.gallery.pageCalls, 1);
      expect(fixture.gallery.forbiddenCalls, 0);
    },
  );

  test(
    'controller creates, pauses, reviews and resumes through one revision policy',
    () async {
      final fixture = _fixture();
      final controller = SessionController(fixture.repository);
      final session = _value(await controller.start(GalleryFilter()));

      final paused = _value(await controller.pause(session.id));
      expect(paused.status, CleaningSessionStatus.paused);
      expect(paused.revision, 1);
      final pausedAgain = _value(await controller.pause(session.id));
      expect(pausedAgain.revision, 1);
      final review = _value(await controller.review(session.id));
      expect(review.status, CleaningSessionStatus.review);
      expect(review.revision, 2);
      _expectFailure(
        await controller.pause(session.id),
        Failure.invalidSessionState,
      );
      final resumed = _value(await controller.resume(session.id));
      expect(resumed.status, CleaningSessionStatus.review);
      expect(resumed.revision, 2);
      final editing = _value(await controller.returnToActive(session.id));
      expect(editing.status, CleaningSessionStatus.active);
      expect(editing.revision, 3);
      expect(resumed.cursor, 0);
      expect(_value(await controller.position(session.id))!.total, 3);
      expect(await _count(fixture.database, 'decision_event'), 0);
      expect(fixture.gallery.pageCalls, 1);
    },
  );

  test('stale revision cannot overwrite a newer transition', () async {
    final fixture = _fixture();
    final session = _value(await fixture.repository.start(GalleryFilter()));
    final paused = _value(
      await fixture.repository.transition(
        session.id,
        SessionTransition.pause,
        expectedRevision: session.revision,
      ),
    );
    _expectFailure(
      await fixture.repository.transition(
        session.id,
        SessionTransition.review,
        expectedRevision: session.revision,
      ),
      Failure.staleRevision,
    );
    final persisted = _value(await fixture.repository.load(session.id))!;
    expect(persisted.status, CleaningSessionStatus.paused);
    expect(persisted.revision, paused.revision);
    expect(persisted.updatedAt, paused.updatedAt);
  });

  test(
    'terminal and recovery states reject every editing transition',
    () async {
      final fixture = _fixture();
      final session = _value(await fixture.repository.start(GalleryFilter()));
      for (final status in [
        CleaningSessionStatus.executing,
        CleaningSessionStatus.completed,
        CleaningSessionStatus.partial,
        CleaningSessionStatus.recoveryRequired,
      ]) {
        await fixture.database.customStatement(
          'UPDATE cleaning_session SET status=?,revision=7 WHERE id=?',
          [status.name, session.id],
        );
        for (final command in SessionTransition.values) {
          _expectFailure(
            await fixture.repository.transition(
              session.id,
              command,
              expectedRevision: 7,
            ),
            Failure.invalidSessionState,
          );
        }
        final persisted = _value(await fixture.repository.load(session.id))!;
        expect(persisted.status, status);
        expect(persisted.revision, 7);
      }
    },
  );

  test(
    'an unfinished operation blocks new snapshots and all same-session commands',
    () async {
      final fixture = _fixture();
      final session = _value(await fixture.repository.start(GalleryFilter()));
      await fixture.database.customStatement(
        'INSERT INTO trash_operation (id,session_id,state,requested_at) '
        'VALUES (?, ?, ?, ?)',
        ['fixture-unresolved-operation', session.id, 'UNKNOWN', 1],
      );
      _expectFailure(
        await fixture.repository.start(GalleryFilter()),
        Failure.busy,
      );
      for (final command in SessionTransition.values) {
        _expectFailure(
          await fixture.repository.transition(
            session.id,
            command,
            expectedRevision: session.revision,
          ),
          Failure.busy,
        );
      }
      expect(await _count(fixture.database, 'cleaning_session'), 1);
      expect(fixture.gallery.pageCalls, 1);

      await fixture.database.customStatement(
        'UPDATE trash_operation SET finished_at=? WHERE id=?',
        [2, 'fixture-unresolved-operation'],
      );
      expect(
        _value(
          await fixture.repository.transition(
            session.id,
            SessionTransition.pause,
            expectedRevision: 0,
          ),
        ).status,
        CleaningSessionStatus.paused,
      );
    },
  );

  test(
    'recovery-required session blocks new snapshot even without an operation row',
    () async {
      final fixture = _fixture();
      final session = _value(await fixture.repository.start(GalleryFilter()));
      await fixture.database.customStatement(
        'UPDATE cleaning_session SET status=? WHERE id=?',
        ['recoveryRequired', session.id],
      );
      _expectFailure(
        await fixture.repository.start(GalleryFilter()),
        Failure.busy,
      );
      expect(fixture.gallery.pageCalls, 1);
      expect(await _count(fixture.database, 'cleaning_session'), 1);
    },
  );

  test('commit rechecks an operation created during preparation', () async {
    final fixture = _fixture();
    final existing = _value(await fixture.repository.start(GalleryFilter()));
    final waiting = Completer<void>();
    final page = Completer<Result<AssetPage>>();
    fixture.gallery.onPage = (_, _, _, _) {
      waiting.complete();
      return page.future;
    };
    final starting = fixture.repository.start(GalleryFilter());
    addTearDown(() async {
      if (!page.isCompleted) page.complete(const Failed(Failure.cancelled));
      await starting;
    });
    await waiting.future;
    await fixture.database.customStatement(
      'INSERT INTO trash_operation (id,session_id,state,requested_at) '
      'VALUES (?, ?, ?, ?)',
      ['fixture-late-operation', existing.id, 'REQUESTED', 1],
    );
    page.complete(Success(AssetPage(items: [sessionFixturePhoto(0)])));

    _expectFailure(await starting, Failure.busy);
    expect(await _count(fixture.database, 'cleaning_session'), 1);
    expect(await _count(fixture.database, 'session_item'), 3);
    expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
  });

  test(
    'unknown session projections are empty and transition is rejected',
    () async {
      final fixture = _fixture();
      expect(_value(await fixture.repository.load('fixture-missing')), isNull);
      expect(
        _value(await fixture.repository.position('fixture-missing')),
        isNull,
      );
      _expectFailure(
        await fixture.repository.transition(
          'fixture-missing',
          SessionTransition.pause,
          expectedRevision: 0,
        ),
        Failure.invalidSessionState,
      );
      expect(fixture.gallery.pageCalls, 0);
    },
  );

  test(
    'file reopen preserves filter, snapshot order, cursor and lifecycle state',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'eng14_session_fixture_',
      );
      final file = File(
        '${directory.path}${Platform.pathSeparator}product.sqlite',
      );
      addTearDown(() async {
        for (final suffix in ['', '-wal', '-shm', '-journal']) {
          final fixtureFile = File('${file.path}$suffix');
          if (await fixtureFile.exists()) await fixtureFile.delete();
        }
        await directory.delete();
      });
      final fixture = _fixture(executor: NativeDatabase(file));
      final filter = GalleryFilter(
        albumId: 'fixture-album',
        startInclusive: DateTime.utc(2026, 12, 1),
        endExclusive: DateTime.utc(2027),
      );
      final session = _value(await fixture.repository.start(filter));
      final paused = _value(
        await fixture.repository.transition(
          session.id,
          SessionTransition.pause,
          expectedRevision: session.revision,
        ),
      );
      await fixture.close();

      final reopened = _fixture(
        executor: NativeDatabase(file),
        gallery: SessionTestGallery(count: 100),
      );
      final loaded = _value(await reopened.repository.load(session.id))!;
      expect(loaded.filter, filter);
      expect(loaded.status, CleaningSessionStatus.paused);
      expect(loaded.revision, paused.revision);
      expect(loaded.cursor, 0);
      expect(loaded.createdAt, session.createdAt);
      final position = _value(await reopened.repository.position(session.id))!;
      expect(position.total, 3);
      expect(position.ordinal, 0);
      expect(position.current!.id, sessionFixturePhoto(0).id);
      expect(reopened.gallery.pageCalls, 0);
      expect(reopened.gallery.forbiddenCalls, 0);
    },
  );

  test(
    '50,000 generated metadata references persist in bounded source pages',
    () async {
      final gallery = SessionTestGallery(count: 50000);
      final fixture = _fixture(gallery: gallery);
      var lastPrepared = 0;
      var progressCalls = 0;
      final session = _value(
        await fixture.repository.start(
          GalleryFilter(),
          onProgress: (prepared) {
            expect(prepared, greaterThanOrEqualTo(lastPrepared));
            lastPrepared = prepared;
            progressCalls++;
          },
        ),
      );

      expect(gallery.pageCalls, 1000);
      expect(gallery.maxRequested, 50);
      expect(gallery.maxReturned, 50);
      expect(gallery.forbiddenCalls, 0);
      expect(lastPrepared, 50000);
      expect(progressCalls, lessThanOrEqualTo(1001));
      final aggregate = await fixture.database
          .customSelect(
            'SELECT COUNT(*) AS count, MIN(ordinal) AS first_ordinal, '
            'MAX(ordinal) AS last_ordinal, COUNT(DISTINCT media_id) AS unique_media '
            'FROM session_item',
          )
          .getSingle();
      expect(aggregate.read<int>('count'), 50000);
      expect(aggregate.read<int>('unique_media'), 50000);
      expect(aggregate.read<int>('first_ordinal'), 0);
      expect(aggregate.read<int>('last_ordinal'), 49999);
      expect(await _count(fixture.staging, 'snapshot_staging_item'), 0);
      final position = _value(await fixture.repository.position(session.id))!;
      expect(position.total, 50000);
      expect(position.current!.id, sessionFixturePhoto(0).id);
    },
    timeout: const Timeout(Duration(seconds: 45)),
  );
}

_SessionFixture _fixture({
  SessionTestGallery? gallery,
  QueryExecutor? executor,
}) {
  final fixture = _SessionFixture(
    gallery: gallery ?? SessionTestGallery(),
    executor: executor,
  );
  addTearDown(fixture.close);
  return fixture;
}

final class _SessionFixture {
  _SessionFixture({required this.gallery, QueryExecutor? executor})
    : database = AppDatabase(executor ?? NativeDatabase.memory()),
      staging = SnapshotStagingDatabase(NativeDatabase.memory()) {
    repository = createRepository();
  }

  final AppDatabase database;
  final SnapshotStagingDatabase staging;
  final SessionTestGallery gallery;
  final clock = _FixtureClock();
  late final DriftSessionRepository repository;
  int _nextId = 0;
  bool _closed = false;

  DriftSessionRepository createRepository() => DriftSessionRepository(
    database: database,
    staging: staging,
    gallery: gallery,
    clock: clock,
    newId: () => 'fixture-generated-${_nextId++}',
  );

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await staging.close();
    } finally {
      try {
        await database.close();
      } finally {
        await gallery.changes.close();
      }
    }
  }
}

final class _FixtureClock implements Clock {
  @override
  DateTime now() => sessionFixtureTime;
}

final class _AfterCommitCancellation extends QueryInterceptor {
  _AfterCommitCancellation(this.cancellation);
  final SnapshotCancellation cancellation;
  bool armed = false;
  bool cancelledAfterCommit = false;

  @override
  Future<void> commitTransaction(TransactionExecutor inner) async {
    await inner.send();
    if (armed) {
      cancelledAfterCommit = true;
      cancellation.cancel();
    }
  }
}

T _value<T>(Result<T> result) {
  expect(result, isA<Success<T>>());
  return (result as Success<T>).value;
}

void _expectFailure<T>(Result<T> result, Failure expected) => expect(
  result,
  isA<Failed<T>>().having((failure) => failure.failure, 'failure', expected),
);

Future<int> _count(GeneratedDatabase database, String table) async {
  final row = await database
      .customSelect('SELECT COUNT(*) AS count FROM $table')
      .getSingle();
  return row.read<int>('count');
}

Future<void> _expectNoProductSnapshot(AppDatabase database) async {
  for (final table in ['cleaning_session', 'session_item', 'media_ref']) {
    expect(
      await _count(database, table),
      0,
      reason: '$table must remain empty',
    );
  }
}
