import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/resume_session.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_resume_repository.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_undo_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/resume_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/undo_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'support/decision_fixture.dart';

void main() {
  late DecisionFixture fixture;
  late DriftResumeRepository repository;
  late FakeGalleryPermissionGateway permissions;
  void bind() => repository = DriftResumeRepository(
    database: fixture.db,
    clock: fixture.clock,
  );
  setUp(() {
    fixture = DecisionFixture();
    bind();
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
  });
  tearDown(() async {
    expect(permissions.requestCalls, 0);
    expect(permissions.manageCalls, 0);
    expect(permissions.settingsCalls, 0);
    await fixture.close();
  });
  ResumeSession useCase() => ResumeSession(
    repository: repository,
    gallery: fixture.gallery,
    permissions: permissions,
  );
  Future<ResumeOutcome> resume({DecisionGuard? current}) async =>
      (await useCase()(
                'decision-fixture-session',
                isCurrent: current ?? () => true,
              )
              as Success<ResumeOutcome>)
          .value;
  Future<SessionPosition> pause() async {
    final before = await fixture.position();
    await fixture.sessions.transition(
      before.session.id,
      SessionTransition.pause,
      expectedRevision: before.session.revision,
    );
    return fixture.position();
  }

  test(
    'cold discovery reads a durable session without enumerating the gallery',
    () async {
      await fixture.start();
      await pause();
      final pagesBefore = fixture.gallery.pageCalls;
      final result = await repository.page() as Success<ResumePage>;
      expect(result.value.items, hasLength(1));
      final position = result.value.items.single;
      expect(position.session.status, CleaningSessionStatus.paused);
      expect(position.ordinal, 0);
      expect(position.total, 3);
      expect(result.value.nextCursor, isNull);
      expect(fixture.gallery.pageCalls, pagesBefore);
      expect(fixture.gallery.resolves, 0);
      expect(() => result.value.items.clear(), throwsUnsupportedError);
    },
  );

  test(
    'resume activates paused position with the same snapshot and no decisions',
    () async {
      await fixture.start();
      final before = await pause();
      final outcome = await resume();
      expect(outcome.position.session.status, CleaningSessionStatus.active);
      expect(outcome.position.session.revision, before.session.revision + 1);
      expect(outcome.position.current!.id, before.current!.id);
      expect(outcome.position.total, 3);
      expect(outcome.skipped, 0);
      expect(await fixture.count('decision_event'), 0);
      expect(await fixture.count('trash_operation'), 0);
      expect(await fixture.count('session_item'), 3);
    },
  );

  test(
    'unavailable first item advances only cursor and leaves its decision NULL',
    () async {
      final before = await fixture.start();
      final missing = before.current!.id;
      fixture.gallery.onResolve = (id) async =>
          Success(id == missing ? null : MediaRef(id: id, isFavorite: false));
      final outcome = await resume();
      expect(outcome.skipped, 1);
      expect(outcome.position.ordinal, 1);
      expect(outcome.position.session.revision, 1);
      expect(outcome.position.total, 3);
      expect(await fixture.count('decision_event'), 0);
      expect(await fixture.count('media_ref'), 3);
      expect(await fixture.count('session_item'), 3);
      expect(
        (await fixture.db.select(fixture.db.sessionItems).get()).every(
          (item) => item.decision == null,
        ),
        isTrue,
      );
    },
  );

  test(
    'all unavailable entries reach review without falsely recording any review decision',
    () async {
      await fixture.start();
      fixture.gallery.missing = true;
      final outcome = await resume();
      expect(outcome.skipped, 3);
      expect(outcome.position.session.status, CleaningSessionStatus.review);
      expect(outcome.position.session.cursor, isNull);
      expect(outcome.position.current, isNull);
      expect(outcome.position.total, 3);
      expect(await fixture.count('decision_event'), 0);
      expect(
        (await fixture.db.select(fixture.db.sessionItems).get()).every(
          (row) => row.decision == null,
        ),
        isTrue,
      );
    },
  );

  test(
    'review resume preserves review and never resolves a photograph',
    () async {
      await fixture.start();
      fixture.gallery.missing = true;
      await resume();
      final before = await fixture.position();
      final resolves = fixture.gallery.resolves;
      final outcome = await resume();
      expect(outcome.position.session.status, CleaningSessionStatus.review);
      expect(outcome.position.session.revision, before.session.revision);
      expect(outcome.skipped, 0);
      expect(fixture.gallery.resolves, resolves);
    },
  );

  for (final problem in ['failed resolve', 'wrong identity', 'throw']) {
    test('$problem does not skip or alter persisted progress', () async {
      final before = await fixture.start();
      fixture.gallery.onResolve = (_) async {
        if (problem == 'throw') throw StateError('Synthetic gallery failure');
        if (problem == 'failed resolve') {
          return const Failed(Failure.galleryUnavailable);
        }
        return Success(
          MediaRef(
            id: const MediaId(
              platform: MediaPlatform.ios,
              nativeId: 'wrong-fixture',
            ),
            isFavorite: false,
          ),
        );
      };
      final result = await useCase()(before.session.id, isCurrent: () => true);
      expect(result, isA<Failed<ResumeOutcome>>());
      final after = await fixture.position();
      expect(after.session.revision, before.session.revision);
      expect(after.session.cursor, before.session.cursor);
      expect(await fixture.count('decision_event'), 0);
    });
  }

  for (final access in [
    PermissionState.denied,
    PermissionState.restricted,
    PermissionState.unknown,
  ]) {
    test(
      '$access cannot turn inaccessible gallery into persisted skips',
      () async {
        final before = await fixture.start();
        permissions.access = accessFor(access);
        fixture.gallery.missing = true;
        final result = await useCase()(
          before.session.id,
          isCurrent: () => true,
        );
        expect(
          result,
          isA<Failed<ResumeOutcome>>().having(
            (r) => r.failure,
            'access',
            Failure.galleryUnavailable,
          ),
        );
        expect(fixture.gallery.resolves, 0);
        expect(
          (await fixture.position()).session.revision,
          before.session.revision,
        );
      },
    );
  }

  test('permission revoked during resolve does not advance cursor', () async {
    final before = await fixture.start();
    fixture.gallery.onResolve = (_) async {
      permissions.access = accessFor(PermissionState.denied);
      return const Success(null);
    };
    expect(
      await useCase()(before.session.id, isCurrent: () => true),
      isA<Failed<ResumeOutcome>>(),
    );
    expect((await fixture.position()).session.revision, 0);
  });

  test(
    'a read scope change during resolve rejects even unchanged limited permission',
    () async {
      final before = await fixture.start();
      permissions.access = accessFor(PermissionState.limited);
      var current = true;
      fixture.gallery.onResolve = (_) async {
        current = false;
        return const Success(null);
      };
      expect(
        await useCase()(before.session.id, isCurrent: () => current),
        isA<Failed<ResumeOutcome>>(),
      );
      expect((await fixture.position()).session.cursor, 0);
      expect((await fixture.position()).session.revision, 0);
    },
  );

  test('stale cursor/revision cannot skip the next, newer item', () async {
    final old = await fixture.start();
    expect(
      await repository.skipUnavailable(old, isCurrent: () => true),
      isA<Success<SessionPosition>>(),
    );
    expect(
      await repository.skipUnavailable(old, isCurrent: () => true),
      isA<Failed<SessionPosition>>().having(
        (r) => r.failure,
        'revision',
        Failure.staleRevision,
      ),
    );
    expect((await fixture.position()).session.cursor, 1);
    expect((await fixture.position()).session.revision, 1);
  });

  test(
    'explicit missing-state skip refuses a photo that became available again',
    () async {
      final before = await fixture.start();
      final result = await useCase().skipUnavailable(
        before,
        isCurrent: () => true,
      );
      expect(
        result,
        isA<Failed<ResumeOutcome>>().having(
          (r) => r.failure,
          'now available',
          Failure.invalidCursor,
        ),
      );
      expect((await fixture.position()).session.revision, 0);
    },
  );

  test(
    'explicit skip rejects stale UI snapshot before touching the gallery',
    () async {
      final before = await fixture.start();
      await repository.skipUnavailable(before, isCurrent: () => true);
      fixture.gallery.missing = true;
      final result = await useCase().skipUnavailable(
        before,
        isCurrent: () => true,
      );
      expect(
        result,
        isA<Failed<ResumeOutcome>>().having(
          (r) => r.failure,
          'stale UI',
          Failure.staleRevision,
        ),
      );
      expect(fixture.gallery.resolves, 0);
      expect((await fixture.position()).session.cursor, 1);
    },
  );

  for (final blocker in [
    'unfinished operation',
    'recovery session',
    'own finished operation',
  ]) {
    test('$blocker prevents resume and skip without altering decisions', () async {
      final before = await fixture.start();
      if (blocker == 'recovery session') {
        await fixture.db.customStatement(
          "INSERT INTO cleaning_session (id,status,filter_json,created_at,updated_at) VALUES ('recovery-fixture','recoveryRequired','{}',0,0)",
        );
      } else {
        await fixture.db.customStatement(
          'INSERT INTO trash_operation (id,session_id,state,requested_at,finished_at) VALUES (?,?,?,?,?)',
          [
            'old-fixture-operation',
            before.session.id,
            blocker == 'unfinished operation' ? 'UNKNOWN' : 'SUCCESS',
            0,
            blocker == 'unfinished operation' ? null : 1,
          ],
        );
      }
      for (final skip in [false, true]) {
        final result = skip
            ? await repository.skipUnavailable(before, isCurrent: () => true)
            : await repository.activate(before, isCurrent: () => true);
        expect(
          result,
          isA<Failed<SessionPosition>>().having(
            (r) => r.failure,
            'barrier',
            Failure.busy,
          ),
        );
      }
      expect((await fixture.position()).session.revision, 0);
      expect(await fixture.count('decision_event'), 0);
    });
  }

  test('commit guard failure rolls back cursor and revision', () async {
    final before = await fixture.start();
    var checks = 0;
    final result = await repository.skipUnavailable(
      before,
      isCurrent: () => ++checks < 4,
    );
    expect(result, isA<Failed<SessionPosition>>());
    expect((await fixture.position()).session.cursor, 0);
    expect((await fixture.position()).session.revision, 0);
    expect(await fixture.count('decision_event'), 0);
  });

  test(
    'SQLite write failure leaves the original cursor and immutable membership',
    () async {
      final before = await fixture.start();
      await fixture.db.customStatement(
        "CREATE TEMP TRIGGER fail_resume BEFORE UPDATE ON cleaning_session BEGIN SELECT RAISE(ABORT,'synthetic resume failure'); END",
      );
      expect(
        await repository.skipUnavailable(before, isCurrent: () => true),
        isA<Failed<SessionPosition>>().having(
          (r) => r.failure,
          'storage',
          Failure.storageUnavailable,
        ),
      );
      expect((await fixture.position()).session.cursor, 0);
      expect(await fixture.count('session_item'), 3);
      expect(await fixture.count('decision_event'), 0);
    },
  );

  test(
    'pagination uses updatedAt/id keyset and keeps terminal sessions out',
    () async {
      await fixture.start();
      for (var i = 0; i < 44; i++) {
        await fixture.db.customStatement(
          'INSERT INTO cleaning_session (id,status,filter_json,created_at,updated_at) VALUES (?,?,?,?,?)',
          [
            'page-fixture-${i.toString().padLeft(2, '0')}',
            i.isEven ? 'paused' : 'review',
            '{}',
            0,
            100,
          ],
        );
      }
      await fixture.db.customStatement(
        "INSERT INTO cleaning_session (id,status,filter_json,created_at,updated_at) VALUES ('terminal-fixture','completed','{}',0,9999999999999)",
      );
      final found = <String>[];
      ResumeCursor? cursor;
      do {
        final page =
            (await repository.page(after: cursor, limit: 20)
                    as Success<ResumePage>)
                .value;
        expect(page.items.length, lessThanOrEqualTo(20));
        found.addAll(page.items.map((item) => item.session.id));
        cursor = page.nextCursor;
      } while (cursor != null);
      expect(found, hasLength(45));
      expect(found.toSet(), hasLength(45));
      expect(found, isNot(contains('terminal-fixture')));
      expect(found.first, 'decision-fixture-session');
      expect(found[1], 'page-fixture-43');
      expect(found.last, 'page-fixture-00');
      expect(await repository.page(limit: 0), isA<Failed<ResumePage>>());
      expect(await repository.page(limit: 51), isA<Failed<ResumePage>>());
    },
  );

  test(
    'undo revisits a skipped NULL item safely without fabricating a keep',
    () async {
      final first = await fixture.start();
      final decision = fixture.command(first);
      expect(
        await fixture.repository.record(decision, isCurrent: () => true),
        isA<Success<DecisionReceipt>>(),
      );
      final second = await fixture.position();
      expect(
        await repository.skipUnavailable(second, isCurrent: () => true),
        isA<Success<SessionPosition>>(),
      );
      final undo = DriftUndoRepository(
        database: fixture.db,
        gallery: fixture.gallery,
        clock: fixture.clock,
      );
      final target =
          (await undo.latest(first.session.id) as Success<UndoTarget?>).value!;
      expect(
        await undo.undo(
          UndoCommand(
            sessionId: first.session.id,
            targetEventId: target.eventId,
            eventId: 'u1:${target.revision}:${'f' * 32}',
            revision: target.revision,
          ),
          isCurrent: () => true,
        ),
        isA<Success<UndoReceipt>>(),
      );
      final restored = await fixture.position();
      expect(restored.session.cursor, 0);
      expect(
        await fixture.repository.record(
          fixture.command(restored, nonce: 2),
          isCurrent: () => true,
        ),
        isA<Success<DecisionReceipt>>(),
      );
      expect((await fixture.position()).session.cursor, 1);
      expect(
        (await fixture.db.select(fixture.db.sessionItems).get()).where(
          (row) => row.decision == 'keep',
        ),
        hasLength(1),
      );
    },
  );

  test(
    'single-flight resume cannot race another explicit skip on its instance',
    () async {
      final before = await fixture.start();
      final entered = Completer<void>();
      final pending = Completer<Result<MediaRef?>>();
      fixture.gallery.onResolve = (_) {
        entered.complete();
        return pending.future;
      };
      final action = useCase();
      final first = action(before.session.id, isCurrent: () => true);
      await entered.future;
      expect(
        await action.skipUnavailable(before, isCurrent: () => true),
        isA<Failed<ResumeOutcome>>().having(
          (r) => r.failure,
          'single flight',
          Failure.busy,
        ),
      );
      pending.complete(Success(before.current));
      expect(await first, isA<Success<ResumeOutcome>>());
    },
  );

  test(
    'reopened SQLite preserves skipped cursor and never expands old membership',
    () async {
      await fixture.close();
      final directory = await Directory.systemTemp.createTemp(
        'gallery-eng23-synthetic-',
      );
      addTearDown(() async {
        // Per-test callbacks precede the group tearDown. Close the reopened
        // SQLite handle here before deleting its directory on Windows.
        await fixture.close();
        final resolved = await directory.resolveSymbolicLinks();
        final tempRoot = await Directory.systemTemp.resolveSymbolicLinks();
        if (Directory(resolved).parent.path.toLowerCase() !=
                tempRoot.toLowerCase() ||
            !resolved
                .split(Platform.pathSeparator)
                .last
                .startsWith('gallery-eng23-synthetic-')) {
          throw StateError(
            'Refusing fixture cleanup outside its temporary directory',
          );
        }
        await Directory(resolved).delete(recursive: true);
      });
      final file = File('${directory.path}/synthetic.sqlite');
      fixture = DecisionFixture(executor: NativeDatabase(file));
      bind();
      final first = await fixture.start();
      await repository.skipUnavailable(first, isCurrent: () => true);
      await fixture.close();
      fixture = DecisionFixture(executor: NativeDatabase(file));
      bind();
      final discovered =
          (await repository.page() as Success<ResumePage>).value.items.single;
      expect(discovered.session.cursor, 1);
      expect(discovered.session.revision, 1);
      expect(discovered.total, 3);
      final pagesBefore = fixture.gallery.pageCalls;
      final resumed = await resume();
      expect(resumed.position.session.cursor, 1);
      expect(resumed.position.total, 3);
      expect(fixture.gallery.pageCalls, pagesBefore);
      expect(await fixture.count('decision_event'), 0);
      expect(await fixture.count('session_item'), 3);
    },
  );
}
