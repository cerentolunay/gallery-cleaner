import '../../../core/result.dart';
import '../../gallery/domain/gallery_repository.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import '../domain/decision_repository.dart';
import '../domain/review_repository.dart';
import '../domain/trash_gateway.dart';
import '../domain/trash_operation_repository.dart';
import '../domain/trash_result.dart';
import 'trash_work_lock.dart';

/// App-lifetime single flight; durable claims are a second, cross-instance fence.
final class ExecuteTrash {
  ExecuteTrash({
    required this.repository,
    required this.gallery,
    required this.gateway,
    required this.newNonce,
    required this.enabled,
    this.nativeTimeout = const Duration(seconds: 65),
    TrashWorkLock? workLock,
  }) : workLock = workLock ?? TrashWorkLock();
  final TrashOperationRepository repository;
  final GalleryRepository gallery;
  final TrashGateway gateway;
  final String Function() newNonce;
  final bool enabled;
  final Duration nativeTimeout;
  final TrashWorkLock workLock;
  bool _busy = false;

  Future<Result<TrashExecutionReport>> call(
    ReviewSnapshot snapshot, {
    required bool confirmed,
    required DecisionGuard isCurrent,
    Future<bool> Function()? refreshAccess,
  }) async {
    if (_busy) return const Failed(Failure.busy);
    if (!confirmed) return const Failed(Failure.cancelled);
    if (!enabled) return const Failed(Failure.trashUnavailable);
    if (snapshot.media.isEmpty) return const Failed(Failure.emptySelection);
    final owner = workLock.acquire();
    if (owner == null) return const Failed(Failure.busy);
    _busy = true;
    try {
      if (!isCurrent()) return const Failed(Failure.galleryUnavailable);
      TrashCapability capability;
      try {
        capability = await gateway.capabilities().timeout(
          const Duration(seconds: 10),
        );
      } catch (_) {
        return const Failed(Failure.trashUnavailable);
      }
      if (capability != TrashCapability.supported) {
        return const Failed(Failure.trashUnavailable);
      }
      // Recheck after the app dialog: never silently remove missing/protected
      // photos from the user's confirmed selection.
      final failure = await _validate(snapshot.media, isCurrent);
      if (failure != null) return Failed(failure);
      Result<TrashPlan> started;
      try {
        started = await repository.begin(
          't1:${newNonce()}',
          snapshot,
          isCurrent: isCurrent,
        );
      } catch (_) {
        return const Failed(Failure.storageUnavailable);
      }
      if (started is Failed<TrashPlan>) return Failed(started.failure);
      final plan = (started as Success<TrashPlan>).value;
      try {
        for (var index = 0; index < plan.batches.length; index++) {
          final batch = plan.batches[index];
          // Later batches may have changed while the prior OS dialog was open.
          if (await _validate(batch.media, isCurrent) != null) break;
          final claimed = await repository.claim(batch, isCurrent: isCurrent);
          if (claimed is Failed<void>) {
            if (claimed.failure == Failure.storageUnavailable) {
              return const Failed(Failure.storageUnavailable);
            }
            break;
          }
          // A claim can commit just before access is lost. Conservatively leave
          // it unresolved; do not issue a request with a stale access gate.
          if (!isCurrent()) break;
          TrashResult result;
          try {
            result = await gateway
                .requestTrash(
                  operationId: batch.operationId,
                  assetIds: batch.media,
                )
                .timeout(nativeTimeout);
          } catch (_) {
            result = _unknown(batch);
          }
          if (!_valid(batch, result)) result = _unknown(batch);
          // Record even after permission loss/route disposal: the OS may already
          // have changed the library. Never turn a verified result into a retry.
          final recorded = await repository.record(batch, result);
          if (recorded is Failed<void>) {
            return const Failed(Failure.storageUnavailable);
          }
          if (result.items.values.any(
            (item) => item.status != TrashItemStatus.success,
          )) {
            break;
          }
          if (index + 1 < plan.batches.length && refreshAccess != null) {
            if (!await refreshAccess()) break;
          }
        }
        return await repository.finish(plan.operationId);
      } catch (_) {
        // Persist failures are uncertain too. No native resend, new batch or
        // automatic reconciliation follows this path (ENG-22 owns recovery).
        return const Failed(Failure.storageUnavailable);
      }
    } finally {
      _busy = false;
      workLock.release(owner);
    }
  }

  Future<Failure?> _validate(List<MediaId> media, DecisionGuard current) async {
    try {
      for (final id in media) {
        if (!current()) return Failure.galleryUnavailable;
        final value = await gallery.resolve(id);
        if (!current() ||
            value is! Success<MediaRef?> ||
            value.value?.id != id) {
          return Failure.galleryUnavailable;
        }
        if (value.value!.isFavorite != false) return Failure.favoriteProtected;
      }
      return current() ? null : Failure.galleryUnavailable;
    } catch (_) {
      return Failure.galleryUnavailable;
    }
  }

  static bool _valid(TrashBatch batch, TrashResult result) =>
      result.operationId == batch.operationId &&
      result.items.length == batch.media.length &&
      batch.media.every(result.items.containsKey) &&
      result.items.values.every(
        (item) =>
            (item.status != TrashItemStatus.success &&
                item.status != TrashItemStatus.cancelled) ||
            item.errorCode == null,
      );

  static TrashResult _unknown(TrashBatch batch) => TrashResult(
    operationId: batch.operationId,
    items: {
      for (final id in batch.media)
        id: const TrashItemOutcome(
          TrashItemStatus.unknown,
          errorCode: TrashErrorCode.unknown,
        ),
    },
  );
}
