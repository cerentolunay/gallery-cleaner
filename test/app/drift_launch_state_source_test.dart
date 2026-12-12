import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/data/drift_launch_state_source.dart';
import 'package:gallery_cleaner/app/navigation/launch_state_source.dart';
import 'package:gallery_cleaner/core/result.dart';

import '../features/cleaning/support/decision_fixture.dart';

void main() {
  late DecisionFixture fixture;
  late _WelcomeSource welcome;
  late DriftLaunchStateSource source;
  setUp(() {
    fixture = DecisionFixture();
    welcome = _WelcomeSource();
    source = DriftLaunchStateSource(database: fixture.db, welcome: welcome);
  });
  tearDown(() => fixture.close());
  Future<LaunchSnapshot> load() async =>
      (await source.load() as Success<LaunchSnapshot>).value;

  Future<void> insert(
    String id,
    String state,
    int updatedAt,
  ) => fixture.db.customStatement(
    'INSERT INTO cleaning_session (id,status,filter_json,created_at,updated_at) VALUES (?,?,?,?,?)',
    [id, state, '{}', 0, updatedAt],
  );

  test(
    'empty DB preserves onboarding delegate without inventing a session',
    () async {
      final snapshot = await load();
      expect(snapshot.welcomeCompleted, isFalse);
      expect(snapshot.resumableSessionId, isNull);
      expect(snapshot.unresolvedSessionId, isNull);
      expect(fixture.gallery.pageCalls, 0);
      expect(fixture.gallery.resolves, 0);
      expect(await fixture.count('trash_operation'), 0);
    },
  );

  test('latest resumable selection is stable by updatedAt then id', () async {
    await insert('fixture-a', 'active', 100);
    await insert('fixture-b', 'paused', 100);
    await insert('fixture-c', 'review', 99);
    await insert('fixture-terminal', 'completed', 999);
    final snapshot = await load();
    expect(snapshot.resumableSessionId, 'fixture-b');
    expect(snapshot.unresolvedSessionId, isNull);
    expect(fixture.gallery.pageCalls, 0);
    expect(fixture.gallery.resolves, 0);
  });

  for (final state in ['executing', 'recoveryRequired']) {
    test(
      '$state appears as unresolved even without a native journal row',
      () async {
        await insert('fixture-resumable', 'paused', 500);
        await insert('fixture-unresolved', state, 10);
        final snapshot = await load();
        expect(snapshot.unresolvedSessionId, 'fixture-unresolved');
        expect(snapshot.resumableSessionId, 'fixture-resumable');
        expect(await fixture.count('decision_event'), 0);
        expect(await fixture.count('trash_operation'), 0);
      },
    );
  }

  test(
    'unfinished journal is discovered independent of the stored session state',
    () async {
      await insert('fixture-pending', 'partial', 100);
      await fixture.db.customStatement(
        "INSERT INTO trash_operation (id,session_id,state,requested_at) VALUES ('fixture-native','fixture-pending','UNKNOWN',0)",
      );
      final snapshot = await load();
      expect(snapshot.unresolvedSessionId, 'fixture-pending');
      expect(snapshot.resumableSessionId, isNull);
      expect(
        (await fixture.db.select(fixture.db.trashOperations).get())
            .single
            .state,
        'UNKNOWN',
      );
      expect(fixture.gallery.resolves, 0);
    },
  );

  test('finished historical journal does not create a recovery gate', () async {
    await insert('fixture-completed', 'completed', 100);
    await fixture.db.customStatement(
      "INSERT INTO trash_operation (id,session_id,state,requested_at,finished_at) VALUES ('fixture-native','fixture-completed','SUCCESS',0,1)",
    );
    expect((await load()).unresolvedSessionId, isNull);
  });

  test(
    'welcome completion delegates and never mutates any session or journal',
    () async {
      await insert('fixture-paused', 'paused', 100);
      expect(await source.completeWelcome(), isA<Success<void>>());
      final snapshot = await load();
      expect(snapshot.welcomeCompleted, isTrue);
      expect(welcome.completions, 1);
      expect(
        (await fixture.db.select(fixture.db.cleaningSessions).get())
            .single
            .status,
        'paused',
      );
      expect(await fixture.count('trash_operation'), 0);
      expect(await fixture.count('decision_event'), 0);
    },
  );

  test(
    'onboarding load failure is preserved without accessing private media',
    () async {
      welcome.failLoad = true;
      expect(
        await source.load(),
        isA<Failed<LaunchSnapshot>>().having(
          (r) => r.failure,
          'failure',
          Failure.storageUnavailable,
        ),
      );
      expect(fixture.gallery.pageCalls, 0);
      expect(fixture.gallery.resolves, 0);
    },
  );

  test('unavailable DB yields typed startup failure', () async {
    // Drift can close a never-opened executor without marking it unavailable.
    // Establish a real connection first, then close that active connection.
    expect(await source.load(), isA<Success<LaunchSnapshot>>());
    await fixture.close();
    expect(
      await source.load(),
      isA<Failed<LaunchSnapshot>>().having(
        (r) => r.failure,
        'storage',
        Failure.storageUnavailable,
      ),
    );
  });
}

final class _WelcomeSource implements LaunchStateSource {
  bool completed = false;
  bool failLoad = false;
  int completions = 0;
  @override
  Future<Result<LaunchSnapshot>> load() async => failLoad
      ? const Failed(Failure.storageUnavailable)
      : Success(LaunchSnapshot(welcomeCompleted: completed));

  @override
  Future<Result<void>> completeWelcome() async {
    completed = true;
    completions++;
    return const Success(null);
  }
}
