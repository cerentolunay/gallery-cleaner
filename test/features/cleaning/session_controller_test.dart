import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/session_controller.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';

void main() {
  group('SessionController.start', () {
    test(
      'forwards the selected filter, cancellation and progress callback',
      () async {
        final filter = GalleryFilter(
          albumId: 'fixture-album',
          startInclusive: DateTime.utc(2026, 1),
          endExclusive: DateTime.utc(2026, 2),
        );
        final cancellation = SnapshotCancellation();
        final progress = <int>[];
        void onProgress(int prepared) => progress.add(prepared);
        final session = _session(filter: filter);
        final outcome = Success(session);
        final repository = _RepositoryFake()
          ..startResult = outcome
          ..preparedCounts = [50, 73];

        final result = await SessionController(
          repository,
        ).start(filter, cancellation: cancellation, onProgress: onProgress);

        expect(
          result,
          isA<Success<CleaningSession>>().having(
            (value) => value.value,
            'session',
            same(session),
          ),
        );
        expect(repository.startCalls, hasLength(1));
        final call = repository.startCalls.single;
        expect(call.filter, same(filter));
        expect(call.cancellation, same(cancellation));
        expect(call.onProgress, same(onProgress));
        expect(progress, [50, 73]);
        cancellation.cancel();
        expect(call.cancellation!.isCancelled, isTrue);
        expect(repository.loadIds, isEmpty);
        expect(repository.transitions, isEmpty);
      },
    );

    for (final failure in [
      Failure.galleryUnavailable,
      Failure.cancelled,
      Failure.busy,
      Failure.emptySelection,
      Failure.storageUnavailable,
    ]) {
      test('returns the typed $failure without retrying', () async {
        final outcome = Failed<CleaningSession>(failure);
        final repository = _RepositoryFake()..startResult = outcome;

        final result = await SessionController(
          repository,
        ).start(GalleryFilter());

        expect(
          result,
          isA<Failed<CleaningSession>>().having(
            (value) => value.failure,
            'failure',
            failure,
          ),
        );
        expect(repository.startCalls, hasLength(1));
        expect(repository.transitions, isEmpty);
      });
    }
  });

  group('SessionController lifecycle commands', () {
    for (final command in SessionTransition.values) {
      test('$command rejects a missing session before writing', () async {
        final repository = _RepositoryFake();

        final result = await _invoke(
          SessionController(repository),
          command,
          'missing-fixture',
        );

        expect(
          result,
          isA<Failed<CleaningSession>>().having(
            (value) => value.failure,
            'failure',
            Failure.invalidSessionState,
          ),
        );
        expect(repository.loadIds, ['missing-fixture']);
        expect(repository.transitions, isEmpty);
      });

      test('$command preserves a load failure before writing', () async {
        final repository = _RepositoryFake()
          ..loadResult = const Failed(Failure.storageUnavailable);

        final result = await _invoke(
          SessionController(repository),
          command,
          'fixture-session',
        );

        expect(
          result,
          isA<Failed<CleaningSession>>().having(
            (value) => value.failure,
            'failure',
            Failure.storageUnavailable,
          ),
        );
        expect(repository.loadIds, ['fixture-session']);
        expect(repository.transitions, isEmpty);
      });

      test('$command uses the freshly loaded revision', () async {
        final loaded = _session(revision: 37);
        final returned = _session(revision: 38);
        final outcome = Success(returned);
        final repository = _RepositoryFake()
          ..loadResult = Success(loaded)
          ..transitionResult = outcome;

        final result = await _invoke(
          SessionController(repository),
          command,
          loaded.id,
        );

        expect(
          result,
          isA<Success<CleaningSession>>().having(
            (value) => value.value,
            'session',
            same(returned),
          ),
        );
        expect(repository.loadIds, [loaded.id]);
        expect(repository.transitions, [
          (id: loaded.id, command: command, expectedRevision: 37),
        ]);
      });
    }

    test('a late stale load cannot overwrite a newer transition', () async {
      final original = _session(revision: 4);
      final newer = _session(status: CleaningSessionStatus.review, revision: 5);
      var persisted = original;
      final delayedLoad = Completer<Result<CleaningSession?>>();
      final firstLoadStarted = Completer<void>();
      var loadCount = 0;
      final repository = _RepositoryFake()
        ..onLoad = (_) {
          if (++loadCount == 1) {
            firstLoadStarted.complete();
            return delayedLoad.future;
          }
          return Future.value(Success(persisted));
        }
        ..onTransition = (id, command, expectedRevision) async {
          // The fake only models the repository's compare-and-set boundary.
          if (expectedRevision != persisted.revision) {
            return const Failed(Failure.staleRevision);
          }
          persisted = newer;
          return Success(persisted);
        };
      final controller = SessionController(repository);

      final delayedPause = controller.pause(original.id);
      await firstLoadStarted.future;
      final review = await controller.review(original.id);
      expect(
        review,
        isA<Success<CleaningSession>>().having(
          (value) => value.value,
          'session',
          same(newer),
        ),
      );

      delayedLoad.complete(Success(original));
      final stale = await delayedPause;

      expect(
        stale,
        isA<Failed<CleaningSession>>().having(
          (value) => value.failure,
          'failure',
          Failure.staleRevision,
        ),
      );
      expect(persisted, same(newer));
      expect(repository.loadIds, [original.id, original.id]);
      expect(repository.transitions, [
        (
          id: original.id,
          command: SessionTransition.review,
          expectedRevision: 4,
        ),
        (
          id: original.id,
          command: SessionTransition.pause,
          expectedRevision: 4,
        ),
      ]);
    });
  });

  group('SessionTransitionPolicy', () {
    // Empty rows explicitly deny every ENG-14 lifecycle command.
    const expected =
        <CleaningSessionStatus, Map<SessionTransition, CleaningSessionStatus>>{
          CleaningSessionStatus.active: {
            SessionTransition.pause: CleaningSessionStatus.paused,
            SessionTransition.resume: CleaningSessionStatus.active,
            SessionTransition.review: CleaningSessionStatus.review,
          },
          CleaningSessionStatus.paused: {
            SessionTransition.pause: CleaningSessionStatus.paused,
            SessionTransition.resume: CleaningSessionStatus.active,
            SessionTransition.review: CleaningSessionStatus.review,
          },
          CleaningSessionStatus.review: {
            SessionTransition.resume: CleaningSessionStatus.review,
            SessionTransition.review: CleaningSessionStatus.review,
            SessionTransition.returnToActive: CleaningSessionStatus.active,
          },
          CleaningSessionStatus.executing: {},
          CleaningSessionStatus.completed: {},
          CleaningSessionStatus.partial: {},
          CleaningSessionStatus.recoveryRequired: {},
        };

    for (final status in CleaningSessionStatus.values) {
      for (final command in SessionTransition.values) {
        test('$status + $command follows the lifecycle table', () {
          expect(expected, contains(status));
          expect(
            SessionTransitionPolicy.next(status, command),
            expected[status]![command],
          );
        });
      }
    }
  });
}

Future<Result<CleaningSession>> _invoke(
  SessionController controller,
  SessionTransition command,
  String id,
) => switch (command) {
  SessionTransition.pause => controller.pause(id),
  SessionTransition.resume => controller.resume(id),
  SessionTransition.review => controller.review(id),
  SessionTransition.returnToActive => controller.returnToActive(id),
};

CleaningSession _session({
  GalleryFilter? filter,
  CleaningSessionStatus status = CleaningSessionStatus.active,
  int revision = 0,
}) => CleaningSession(
  id: 'fixture-session',
  filter: filter ?? GalleryFilter(),
  status: status,
  revision: revision,
  createdAt: DateTime.utc(2026, 1),
  updatedAt: DateTime.utc(2026, 1, 1, 0, revision),
  cursor: 0,
);

typedef _Load = Future<Result<CleaningSession?>> Function(String id);
typedef _Transition =
    Future<Result<CleaningSession>> Function(
      String id,
      SessionTransition command,
      int expectedRevision,
    );

final class _RepositoryFake implements SessionRepository {
  Result<CleaningSession> startResult = const Failed(
    Failure.storageUnavailable,
  );
  Result<CleaningSession?> loadResult = const Success(null);
  Result<CleaningSession> transitionResult = const Failed(
    Failure.invalidSessionState,
  );
  List<int> preparedCounts = [];
  _Load? onLoad;
  _Transition? onTransition;

  final startCalls =
      <
        ({
          GalleryFilter filter,
          SnapshotCancellation? cancellation,
          void Function(int)? onProgress,
        })
      >[];
  final loadIds = <String>[];
  final transitions =
      <({String id, SessionTransition command, int expectedRevision})>[];

  @override
  Future<Result<CleaningSession>> start(
    GalleryFilter filter, {
    SnapshotCancellation? cancellation,
    void Function(int prepared)? onProgress,
  }) async {
    startCalls.add((
      filter: filter,
      cancellation: cancellation,
      onProgress: onProgress,
    ));
    for (final prepared in preparedCounts) {
      onProgress?.call(prepared);
    }
    return startResult;
  }

  @override
  Future<Result<CleaningSession?>> load(String sessionId) async {
    loadIds.add(sessionId);
    final handler = onLoad;
    if (handler != null) return handler(sessionId);
    return loadResult;
  }

  @override
  Future<Result<SessionPosition?>> position(String sessionId) =>
      throw UnimplementedError('Position is outside these lifecycle tests.');

  @override
  Future<Result<CleaningSession>> transition(
    String sessionId,
    SessionTransition command, {
    required int expectedRevision,
  }) async {
    transitions.add((
      id: sessionId,
      command: command,
      expectedRevision: expectedRevision,
    ));
    final handler = onTransition;
    if (handler != null) return handler(sessionId, command, expectedRevision);
    return transitionResult;
  }
}
