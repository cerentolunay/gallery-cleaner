import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/execute_trash.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'support/trash_execution_fixture.dart';

class LifecycleTrashGateway extends RecordingTrashGateway
    implements TrashConfirmationGate {
  int readinessCalls = 0;
  Future<bool> Function(int call)? onReady;
  @override
  Future<bool> waitUntilReady() {
    readinessCalls++;
    return onReady?.call(readinessCalls) ?? Future.value(true);
  }
}

void main() {
  late TrashExecutionFixture f;
  late LifecycleTrashGateway gate;
  setUp(() {
    f = TrashExecutionFixture();
    gate = LifecycleTrashGateway();
  });
  tearDown(() => f.close());
  ExecuteTrash useCase() => ExecuteTrash(
    repository: f.operations,
    gallery: f.gallery,
    gateway: gate,
    newNonce: () => 'a' * 32,
    enabled: true,
    readinessTimeout: const Duration(milliseconds: 500),
  );
  for (final problem in ['not ready', 'exception', 'timeout']) {
    test(
      '$problem before presentation stops without claiming or native submission',
      () async {
        final snapshot = await f.prepare(count: 101);
        gate.onReady = (_) => problem == 'timeout'
            ? Completer<bool>().future
            : problem == 'exception'
            ? Future.error(StateError('lifecycle unavailable'))
            : Future.value(false);
        final value =
            await useCase()(snapshot, confirmed: true, isCurrent: () => true)
                as Success<TrashExecutionReport>;
        expect(value.value.notRequested, 101);
        expect(value.value.unknown, 0);
        expect(gate.requests, isEmpty);
        expect(gate.reconciles, 0);
        expect(
          (await f.db.select(f.db.trashOperations).get()).every(
            (r) => r.finishedAt != null,
          ),
          isTrue,
        );
      },
    );
  }
  test(
    'waits for resume before refreshing permission and starting the next batch',
    () async {
      final snapshot = await f.prepare(count: 101);
      final resumed = Completer<bool>();
      final waiting = Completer<void>();
      var current = true, refreshes = 0;
      gate.onRequest = (batch) async {
        current = false;
        return RecordingTrashGateway.outcome(batch, TrashItemStatus.success);
      };
      gate.onReady = (call) {
        if (call == 2) {
          waiting.complete();
          return resumed.future;
        }
        return Future.value(true);
      };
      final run = useCase()(
        snapshot,
        confirmed: true,
        isCurrent: () => current,
        refreshAccess: () async {
          refreshes++;
          expect(resumed.isCompleted, isTrue);
          current = true;
          return true;
        },
      );
      await Future.any([waiting.future, run]);
      expect(waiting.isCompleted, isTrue);
      expect(gate.requests.length, 1);
      expect(refreshes, 0);
      resumed.complete(true);
      final result = await run as Success<TrashExecutionReport>;
      expect(result.value.success, 101);
      expect(refreshes, 1);
      expect(gate.requests.length, 2);
    },
  );
  test(
    'unavailable foreground after first success preserves remaining batch',
    () async {
      final snapshot = await f.prepare(count: 101);
      gate.onReady = (call) async => call == 1;
      var refreshes = 0;
      final result =
          await useCase()(
                snapshot,
                confirmed: true,
                isCurrent: () => true,
                refreshAccess: () async {
                  refreshes++;
                  return true;
                },
              )
              as Success<TrashExecutionReport>;
      expect(
        [result.value.success, result.value.notRequested, result.value.unknown],
        [100, 1, 0],
      );
      expect(gate.requests.length, 1);
      expect(refreshes, 0);
    },
  );
  test(
    'fresh favorite during readiness wait is checked before the first claim',
    () async {
      final snapshot = await f.prepare(count: 101);
      gate.onReady = (_) async {
        f.gallery.favorite = true;
        return true;
      };
      final result =
          await useCase()(snapshot, confirmed: true, isCurrent: () => true)
              as Success<TrashExecutionReport>;
      expect(result.value.notRequested, 101);
      expect(gate.requests, isEmpty);
    },
  );
}
