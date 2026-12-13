import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'support/trash_execution_fixture.dart';

class ChangedPlanRepository implements TrashOperationRepository {
  ChangedPlanRepository(this.inner, this.change);
  final TrashOperationRepository inner;
  final TrashPlan Function(TrashPlan) change;
  int claims = 0, records = 0, finishes = 0;
  @override
  Future<Result<TrashPlan>> begin(
    String id,
    ReviewSnapshot snapshot, {
    required DecisionGuard isCurrent,
  }) async {
    final value = await inner.begin(id, snapshot, isCurrent: isCurrent);
    return value is Success<TrashPlan> ? Success(change(value.value)) : value;
  }

  @override
  Future<Result<void>> claim(
    TrashBatch batch, {
    required DecisionGuard isCurrent,
  }) {
    claims++;
    return inner.claim(batch, isCurrent: isCurrent);
  }

  @override
  Future<Result<void>> record(TrashBatch batch, TrashResult result) {
    records++;
    return inner.record(batch, result);
  }

  @override
  Future<Result<TrashExecutionReport>> finish(String id) {
    finishes++;
    return inner.finish(id);
  }
}

void main() {
  late TrashExecutionFixture f;
  setUp(() => f = TrashExecutionFixture());
  tearDown(() => f.close());
  for (final mutation in [
    'wrong root',
    'empty plan',
    'missing tail',
    'duplicate batch',
    'wrong child id',
    'foreign media',
    'reordered media',
    'oversized batch',
    'empty child',
    'noncanonical partition',
  ]) {
    test(
      'confirmed selection rejects $mutation before any claim or native request',
      () async {
        final snapshot = await f.prepare(count: 201);
        final repository = ChangedPlanRepository(f.operations, (plan) {
          var root = plan.operationId;
          var batches = plan.batches.toList();
          final all = batches.expand((b) => b.media).toList();
          if (mutation == 'wrong root') root = 't1:${'e' * 32}';
          if (mutation == 'empty plan') batches = [];
          if (mutation == 'missing tail') batches.removeLast();
          if (mutation == 'duplicate batch') batches[1] = batches.first;
          if (mutation == 'wrong child id') {
            batches[0] = TrashBatch(
              operationId: '$root.b00000004',
              media: batches.first.media,
            );
          }
          if (mutation == 'foreign media') {
            final ids = batches.first.media.toList();
            ids[0] = const MediaId(
              platform: MediaPlatform.android,
              nativeId: '999999',
              volume: 'external',
            );
            batches[0] = TrashBatch(
              operationId: batches.first.operationId,
              media: ids,
            );
          }
          if (mutation == 'reordered media') {
            batches[0] = TrashBatch(
              operationId: batches.first.operationId,
              media: batches.first.media.reversed.toList(),
            );
          }
          if (mutation == 'oversized batch') {
            batches = [
              TrashBatch(operationId: batches.first.operationId, media: all),
            ];
          }
          if (mutation == 'empty child') {
            batches[0] = TrashBatch(
              operationId: batches.first.operationId,
              media: [],
            );
          }
          if (mutation == 'noncanonical partition') {
            batches = [
              TrashBatch(
                operationId: '$root.b00000000',
                media: all.take(99).toList(),
              ),
              TrashBatch(
                operationId: '$root.b00000001',
                media: all.skip(99).take(100).toList(),
              ),
              TrashBatch(
                operationId: '$root.b00000002',
                media: all.skip(199).toList(),
              ),
            ];
          }
          return TrashPlan(operationId: root, batches: batches);
        });
        final value = await f.useCase(repository: repository)(
          snapshot,
          confirmed: true,
          isCurrent: () => true,
        );
        expect(
          value,
          isA<Failed<TrashExecutionReport>>().having(
            (e) => e.failure,
            'uncertain begin',
            Failure.storageUnavailable,
          ),
        );
        expect(repository.claims, 0);
        expect(repository.records, 0);
        expect(repository.finishes, 0);
        expect(f.trash.requests, isEmpty);
        expect(f.trash.reconciles, 0);
        // begin has already committed: preserve its journal for explicit recovery.
        final rows = await f.db.select(f.db.trashOperations).get();
        expect(rows.length, 4);
        expect(rows.every((row) => row.finishedAt == null), isTrue);
      },
    );
  }
}
