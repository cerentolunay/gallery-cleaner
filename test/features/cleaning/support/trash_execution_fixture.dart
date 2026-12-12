import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/execute_trash.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'review_fixture.dart';

class RecordingTrashGateway implements TrashGateway {
  TrashCapability capability = TrashCapability.supported;
  int checks = 0, reconciles = 0;
  final requests = <TrashBatch>[];
  Future<TrashResult> Function(TrashBatch)? onRequest;
  @override
  Future<TrashCapability> capabilities() async {
    checks++;
    return capability;
  }

  @override
  Future<TrashResult> requestTrash({
    required String operationId,
    required List<MediaId> assetIds,
  }) async {
    final batch = TrashBatch(operationId: operationId, media: assetIds);
    requests.add(batch);
    return onRequest == null
        ? outcome(batch, TrashItemStatus.success)
        : await onRequest!(batch);
  }

  @override
  Future<TrashResult> reconcile({
    required String operationId,
    required List<MediaId> assetIds,
  }) async {
    reconciles++;
    throw StateError('Automatic reconciliation is outside ENG-21');
  }

  static TrashResult outcome(TrashBatch batch, TrashItemStatus status) =>
      TrashResult(
        operationId: batch.operationId,
        items: {for (final id in batch.media) id: TrashItemOutcome(status)},
      );
}

class TrashExecutionFixture extends ReviewFixture {
  TrashExecutionFixture({super.executor});
  final trash = RecordingTrashGateway();
  late final operations = DriftTrashOperationRepository(
    database: db,
    clock: clock,
  );
  int nonce = 0;
  ExecuteTrash useCase({
    bool enabled = true,
    TrashOperationRepository? repository,
    Duration nativeTimeout = const Duration(seconds: 65),
  }) => ExecuteTrash(
    repository: repository ?? operations,
    gallery: gallery,
    gateway: trash,
    enabled: enabled,
    nativeTimeout: nativeTimeout,
    newNonce: () => (++nonce).toRadixString(16).padLeft(32, '0'),
  );

  Future<ReviewSnapshot> prepare({int count = 3}) async {
    await startReview();
    await db.transaction(() async {
      for (var i = 3; i < count; i++) {
        await db.customStatement(
          "INSERT INTO media_ref (id,platform,native_id,volume,favorite,last_seen_at) VALUES (?,'android',?,'external',0,0)",
          ['fixture-extra-$i', '${10000 + i}'],
        );
        await db.customStatement(
          "INSERT INTO session_item (session_id,media_id,ordinal,decision) VALUES ('decision-fixture-session',?,?,'candidate')",
          ['fixture-extra-$i', i],
        );
      }
    });
    final selection =
        (await review.prepare(
                  'decision-fixture-session',
                  (await page()).revision,
                  isCurrent: () => true,
                )
                as Success<ReviewSelection>)
            .value;
    return ReviewSnapshot(
      sessionId: selection.sessionId,
      revision: selection.revision,
      media: selection.items.map((item) => item.id).toList(),
      knownBytes: selection.items.fold(
        0,
        (sum, item) => sum + (item.bytes ?? 0),
      ),
      unknownSizes: selection.items.where((item) => item.bytes == null).length,
    );
  }
}
