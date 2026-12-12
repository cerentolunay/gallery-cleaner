import '../session_providers.dart';
import '../domain/cleaning_session.dart';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/database_providers.dart';
import '../../../core/clock.dart';
import '../../../core/result.dart';
import '../../gallery/application/gallery_read_scope.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/gallery_permission_providers.dart';
import '../../gallery/gallery_repository_providers.dart';
import '../data/drift_decision_repository.dart';
import '../data/drift_undo_repository.dart';
import '../domain/decision_repository.dart';
import '../domain/session_repository.dart';
import '../domain/swipe_decision.dart';
import '../domain/undo_repository.dart';
import '../domain/review_repository.dart';
import '../domain/trash_operation_repository.dart';
import '../review_providers.dart';
import '../trash_execution_providers.dart';
import '../trash_recovery_providers.dart';
import '../resume_providers.dart';
import '../domain/resume_repository.dart';
import 'undo_decision.dart';
import 'recent_session.dart';
import 'record_decision.dart';
import 'swipe_snapshot.dart';

final decisionRepositoryProvider = Provider<DecisionRepository>(
  (ref) => DriftDecisionRepository(
    database: ref.watch(appDatabaseProvider),
    gallery: ref.watch(galleryRepositoryProvider),
    clock: const _DecisionClock(),
  ),
);

final decisionNonceProvider = Provider<String Function()>(
  (ref) => () {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  },
);

final recordDecisionProvider = Provider<RecordDecision>(
  (ref) => RecordDecision(
    ref.watch(decisionRepositoryProvider),
    ref.watch(decisionNonceProvider),
  ),
);

final undoRepositoryProvider = Provider<UndoRepository>(
  (ref) => DriftUndoRepository(
    database: ref.watch(appDatabaseProvider),
    gallery: ref.watch(galleryRepositoryProvider),
    clock: const _DecisionClock(),
  ),
);
final undoDecisionProvider = Provider<UndoDecision>(
  (ref) => UndoDecision(
    ref.watch(undoRepositoryProvider),
    ref.watch(decisionNonceProvider),
  ),
);

final undoTargetProvider = FutureProvider.autoDispose
    .family<UndoTarget?, String>((ref, id) async {
      if (!ref.watch(galleryPermissionProvider).canRead) return null;
      final snapshot = ref.watch(swipeSnapshotProvider(id));
      if (snapshot.isLoading ||
          snapshot.hasError ||
          snapshot.asData?.value == null) {
        return null;
      }
      final result = await ref.watch(undoRepositoryProvider).latest(id);
      if (result is Success<UndoTarget?>) return result.value;
      throw StateError('Undo unavailable');
    }, retry: (_, _) => null);

typedef DecisionKey = ({String sessionId, MediaId mediaId, int revision});
DecisionKey? decisionKey(SessionPosition position) => position.current == null
    ? null
    : (
        sessionId: position.session.id,
        mediaId: position.current!.id,
        revision: position.session.revision,
      );
DecisionKey _commandKey(DecisionCommand command) => (
  sessionId: command.sessionId,
  mediaId: command.mediaId,
  revision: command.revision,
);

final class SwipeWriteState {
  const SwipeWriteState({
    this.busy = false,
    this.retry,
    this.committed,
    this.failure,
    this.undoRetry,
    this.undoing = false,
    this.undoSessionId,
    this.reviewRetry,
    this.reviewSessionId,
    this.trashSessionId,
    this.trashReport,
    this.trashInDoubt = false,
  });
  final bool busy;
  final DecisionCommand? retry;
  final DecisionKey? committed;
  final Failure? failure;
  final UndoCommand? undoRetry;
  final bool undoing;
  final String? undoSessionId;
  final ReviewCommand? reviewRetry;
  final String? reviewSessionId;
  final String? trashSessionId;
  final TrashExecutionReport? trashReport;
  final bool trashInDoubt;
  bool get unresolved =>
      retry != null || undoRetry != null || reviewRetry != null || trashInDoubt;
}

// Application lifetime, not card/provider-read lifetime: access changes, route
// replacement and thumbnail rebuilding cannot release an outstanding write.
final swipeControllerProvider =
    NotifierProvider<SwipeController, SwipeWriteState>(SwipeController.new);

class SwipeController extends Notifier<SwipeWriteState> {
  @override
  SwipeWriteState build() {
    ref.listen(trashRecoveryControllerProvider, (previous, next) {
      if (next.checked &&
          !next.busy &&
          !next.blocked &&
          state.trashInDoubt &&
          !state.busy) {
        final id = state.trashSessionId;
        state = SwipeWriteState(
          trashSessionId: id,
          trashReport: next.report?.reports[id],
        );
        ref.invalidate(swipeSnapshotProvider);
        ref.invalidate(reviewPageProvider);
        ref.read(reviewEpochProvider.notifier).changed();
        ref.invalidate(undoTargetProvider);
      }
    });
    return const SwipeWriteState();
  }

  bool get _recoveryBlocked {
    final recovery = ref.read(trashRecoveryControllerProvider);
    return recovery.busy || recovery.blocked;
  }

  Future<bool> decide(SessionPosition position, SwipeDecision decision) async {
    if (state.busy ||
        state.trashInDoubt ||
        _recoveryBlocked ||
        state.reviewRetry != null ||
        state.undoRetry != null ||
        state.committed == decisionKey(position) ||
        !ref.read(galleryPermissionProvider).canRead) {
      return false;
    }
    final retry = state.retry;
    if (retry != null &&
        (_commandKey(retry) != decisionKey(position) ||
            retry.decision != decision)) {
      return false;
    }
    final useCase = ref.read(recordDecisionProvider);
    final command = retry ?? useCase.prepare(position, decision);
    if (command == null) return false;
    return _write(command, useCase);
  }

  Future<bool> retry() async {
    if (state.trashInDoubt || _recoveryBlocked) return false;
    if (state.reviewRetry case final command?) {
      if (state.busy || !ref.read(galleryPermissionProvider).canRead) {
        return false;
      }
      return _reviewWrite(command);
    }
    if (state.undoRetry != null) {
      if (state.busy || !ref.read(galleryPermissionProvider).canRead) {
        return false;
      }
      return _undoWrite(state.undoRetry!, ref.read(undoDecisionProvider));
    }
    final command = state.retry;
    if (command == null ||
        state.busy ||
        !ref.read(galleryPermissionProvider).canRead) {
      return false;
    }
    return _write(command, ref.read(recordDecisionProvider));
  }

  Future<bool> _write(DecisionCommand command, RecordDecision useCase) async {
    final access = ref.read(galleryPermissionProvider);
    final scope = ref.read(galleryReadScopeProvider);
    bool current() =>
        ref.mounted &&
        ref.read(galleryPermissionProvider).canRead &&
        ref.read(galleryPermissionProvider).revision == access.revision &&
        identical(ref.read(galleryReadScopeProvider), scope);
    state = SwipeWriteState(
      busy: true,
      retry: state.retry,
      committed: state.committed,
    );
    Result<DecisionReceipt> result;
    try {
      result = await useCase(command, isCurrent: current);
    } catch (_) {
      result = const Failed(Failure.storageUnavailable);
    }
    if (!ref.mounted) return result is Success<DecisionReceipt>;
    if (result is Success<DecisionReceipt> &&
        result.value.eventId == command.eventId) {
      state = SwipeWriteState(committed: _commandKey(command));
      ref.invalidate(swipeSnapshotProvider(command.sessionId));
      ref.invalidate(undoTargetProvider(command.sessionId));
      ref.invalidate(reviewPageProvider);
      ref.read(reviewEpochProvider.notifier).changed();
      ref.read(recentSessionProvider.notifier).remember(command.sessionId);
      return true;
    }
    final failure = result is Failed<DecisionReceipt>
        ? result.failure
        : Failure.storageUnavailable;
    state = SwipeWriteState(
      retry: failure == Failure.storageUnavailable ? command : null,
      committed: state.committed,
      failure: failure,
    );
    if (failure == Failure.staleRevision ||
        failure == Failure.invalidCursor ||
        failure == Failure.invalidSessionState ||
        failure == Failure.favoriteProtected) {
      ref.invalidate(swipeSnapshotProvider(command.sessionId));
      ref.invalidate(undoTargetProvider(command.sessionId));
    }
    return false;
  }

  Future<bool> undo(UndoTarget target) async {
    if (state.busy ||
        state.trashInDoubt ||
        _recoveryBlocked ||
        state.reviewRetry != null ||
        state.retry != null ||
        !ref.read(galleryPermissionProvider).canRead) {
      return false;
    }
    final retry = state.undoRetry;
    if (retry != null &&
        (retry.sessionId != target.sessionId ||
            retry.targetEventId != target.eventId ||
            retry.revision != target.revision)) {
      return false;
    }
    final useCase = ref.read(undoDecisionProvider);
    return _undoWrite(retry ?? useCase.prepare(target), useCase);
  }

  Future<bool> _undoWrite(UndoCommand command, UndoDecision useCase) async {
    final access = ref.read(galleryPermissionProvider);
    final scope = ref.read(galleryReadScopeProvider);
    bool current() =>
        ref.mounted &&
        ref.read(galleryPermissionProvider).canRead &&
        ref.read(galleryPermissionProvider).revision == access.revision &&
        identical(ref.read(galleryReadScopeProvider), scope);
    state = SwipeWriteState(
      busy: true,
      undoRetry: state.undoRetry,
      committed: state.committed,
      undoing: true,
      undoSessionId: command.sessionId,
    );
    Result<UndoReceipt> result;
    try {
      result = await useCase(command, isCurrent: current);
    } catch (_) {
      result = const Failed(Failure.storageUnavailable);
    }
    if (!ref.mounted) return result is Success<UndoReceipt>;
    if (result is Success<UndoReceipt> &&
        result.value.eventId == command.eventId &&
        result.value.targetEventId == command.targetEventId) {
      state = const SwipeWriteState();
      ref.invalidate(swipeSnapshotProvider(command.sessionId));
      ref.invalidate(undoTargetProvider(command.sessionId));
      ref.invalidate(reviewPageProvider);
      ref.read(reviewEpochProvider.notifier).changed();
      ref.read(recentSessionProvider.notifier).remember(command.sessionId);
      return true;
    }
    final failure = result is Failed<UndoReceipt>
        ? result.failure
        : Failure.storageUnavailable;
    state = SwipeWriteState(
      undoing: true,
      undoSessionId: command.sessionId,
      undoRetry: failure == Failure.storageUnavailable ? command : null,
      committed: state.committed,
      failure: failure,
    );
    if (failure != Failure.storageUnavailable) {
      ref.invalidate(undoTargetProvider(command.sessionId));
      ref.invalidate(swipeSnapshotProvider(command.sessionId));
    }
    return false;
  }

  Future<bool> editReview(ReviewPage page, {MediaId? remove}) async {
    if (state.busy ||
        state.unresolved ||
        _recoveryBlocked ||
        !ref.read(galleryPermissionProvider).canRead ||
        page.blocked) {
      return false;
    }
    return _reviewWrite(
      ReviewCommand(
        sessionId: page.sessionId,
        revision: page.revision,
        eventId: 'r1:${page.revision}:${ref.read(decisionNonceProvider)()}',
        edit: remove == null ? ReviewEdit.clear : ReviewEdit.remove,
        mediaId: remove,
      ),
    );
  }

  Future<bool> editReviewCommand(ReviewCommand command) async {
    if (state.busy ||
        state.unresolved ||
        _recoveryBlocked ||
        !ref.read(galleryPermissionProvider).canRead) {
      return false;
    }
    return _reviewWrite(command);
  }

  Future<bool> _reviewWrite(ReviewCommand command) async {
    final access = ref.read(galleryPermissionProvider);
    final scope = ref.read(galleryReadScopeProvider);
    bool current() =>
        ref.mounted &&
        ref.read(galleryPermissionProvider).canRead &&
        ref.read(galleryPermissionProvider).revision == access.revision &&
        identical(ref.read(galleryReadScopeProvider), scope);
    state = SwipeWriteState(
      busy: true,
      reviewRetry: state.reviewRetry,
      reviewSessionId: command.sessionId,
    );
    Result<ReviewReceipt> result;
    try {
      result = await ref
          .read(reviewRepositoryProvider)
          .edit(command, isCurrent: current);
    } catch (_) {
      result = const Failed(Failure.storageUnavailable);
    }
    if (!ref.mounted) return result is Success<ReviewReceipt>;
    final saved =
        result is Success<ReviewReceipt> &&
        result.value.eventId == command.eventId;
    final failure = result is Failed<ReviewReceipt>
        ? result.failure
        : Failure.storageUnavailable;
    state = saved
        ? const SwipeWriteState()
        : SwipeWriteState(
            reviewSessionId: command.sessionId,
            failure: failure,
            reviewRetry: failure == Failure.storageUnavailable ? command : null,
          );
    ref.invalidate(swipeSnapshotProvider(command.sessionId));
    ref.invalidate(undoTargetProvider(command.sessionId));
    ref.invalidate(reviewPageProvider);
    ref.read(reviewEpochProvider.notifier).changed();
    if (saved) {
      ref.read(recentSessionProvider.notifier).remember(command.sessionId);
    }
    return saved;
  }

  Future<CleaningSession?> openReview(String id) async {
    if (state.busy ||
        state.unresolved ||
        _recoveryBlocked ||
        !ref.read(galleryPermissionProvider).canRead) {
      return null;
    }
    state = const SwipeWriteState(busy: true);
    Result<CleaningSession> result;
    try {
      result = await ref.read(sessionControllerProvider).review(id);
    } catch (_) {
      result = const Failed(Failure.storageUnavailable);
    }
    if (!ref.mounted) return null;
    state = result is Success<CleaningSession>
        ? const SwipeWriteState()
        : SwipeWriteState(failure: (result as Failed<CleaningSession>).failure);
    ref.invalidate(swipeSnapshotProvider(id));
    ref.invalidate(reviewPageProvider);
    ref.read(reviewEpochProvider.notifier).changed();
    return result is Success<CleaningSession> ? result.value : null;
  }

  Future<CleaningSession?> leaveReview(String id) async {
    final recovery = ref.read(trashRecoveryControllerProvider);
    if (state.busy ||
        state.retry != null ||
        state.undoRetry != null ||
        state.reviewRetry != null ||
        recovery.busy ||
        !ref.read(galleryPermissionProvider).canRead) {
      return null;
    }
    if (state.trashInDoubt || recovery.blocked) {
      // A read-only exit must preserve uncertainty and must not reactivate the
      // session, clear the global gate or send another native operation.
      try {
        final loaded = await ref.read(sessionControllerProvider).load(id);
        return loaded is Success<CleaningSession?> ? loaded.value : null;
      } catch (_) {
        return null;
      }
    }
    state = const SwipeWriteState(busy: true);
    CleaningSession? session;
    try {
      final controller = ref.read(sessionControllerProvider);
      final loaded = await controller.load(id);
      if (loaded is Success<CleaningSession?> &&
          loaded.value?.status == CleaningSessionStatus.review) {
        session = loaded.value;
        final review = await ref.read(reviewRepositoryProvider).page((
          sessionId: id,
          after: null,
          revision: session!.revision,
        ));
        if (review is! Success<ReviewPage>) {
          session = null;
        } else if (!review.value.blocked && session.cursor != null) {
          final active = await controller.returnToActive(id);
          session = active is Success<CleaningSession> ? active.value : null;
        }
      } else if (loaded is Success<CleaningSession?> &&
          loaded.value != null &&
          {
            CleaningSessionStatus.completed,
            CleaningSessionStatus.partial,
            CleaningSessionStatus.executing,
            CleaningSessionStatus.recoveryRequired,
          }.contains(loaded.value!.status)) {
        session = loaded.value;
      } else if (loaded is Success<CleaningSession?> &&
          loaded.value?.status == CleaningSessionStatus.active &&
          loaded.value!.cursor != null) {
        // A lost transition acknowledgement may already have committed ACTIVE.
        session = loaded.value;
      }
    } catch (_) {
      session = null;
    }
    if (!ref.mounted) return null;
    state = session == null
        ? const SwipeWriteState(failure: Failure.storageUnavailable)
        : const SwipeWriteState();
    ref.invalidate(swipeSnapshotProvider(id));
    ref.invalidate(reviewPageProvider);
    ref.read(reviewEpochProvider.notifier).changed();
    return session;
  }

  /// The dialog calls this only on its explicit confirm action. It shares the
  /// write lock with swipe/undo/review and is never an automatic retry target.
  Future<void> executeTrash(ReviewSnapshot snapshot) async {
    if (state.busy ||
        state.trashInDoubt ||
        _recoveryBlocked ||
        state.retry != null ||
        state.undoRetry != null ||
        state.reviewRetry != null ||
        !ref.read(galleryPermissionProvider).canRead) {
      return;
    }
    state = SwipeWriteState(busy: true, trashSessionId: snapshot.sessionId);
    Result<TrashExecutionReport> result;
    try {
      result = await ref.read(executeTrashProvider)(
        snapshot,
        confirmed: true,
        isCurrent: () =>
            ref.mounted && ref.read(galleryPermissionProvider).canRead,
        refreshAccess: () async {
          if (!ref.mounted) return false;
          // Read-only permission refresh after an OS dialog. No permission
          // request, selection picker or automatic native resubmission.
          await ref.read(galleryPermissionProvider.notifier).refresh();
          return ref.mounted && ref.read(galleryPermissionProvider).canRead;
        },
      );
    } catch (_) {
      result = const Failed(Failure.storageUnavailable);
    }
    if (!ref.mounted) return;
    final report = result is Success<TrashExecutionReport>
        ? result.value
        : null;
    final failure = result is Failed<TrashExecutionReport>
        ? result.failure
        : null;
    state = SwipeWriteState(
      trashSessionId: snapshot.sessionId,
      trashReport: report,
      failure: failure,
      trashInDoubt:
          failure == Failure.storageUnavailable ||
          report?.status == TrashExecutionStatus.recoveryRequired,
    );
    if (state.trashInDoubt) {
      ref.read(trashRecoveryControllerProvider.notifier).markPending();
    }
    ref.invalidate(reviewPageProvider);
    ref.read(reviewEpochProvider.notifier).changed();
    ref.invalidate(swipeSnapshotProvider(snapshot.sessionId));
    ref.invalidate(undoTargetProvider(snapshot.sessionId));
    ref.read(recentSessionProvider.notifier).remember(snapshot.sessionId);
  }

  Future<Result<ResumeOutcome>> resumeSaved(
    String id, {
    SessionPosition? missing,
  }) async {
    if (state.busy ||
        state.trashInDoubt ||
        _recoveryBlocked ||
        state.retry != null ||
        state.undoRetry != null ||
        state.reviewRetry != null ||
        !ref.read(galleryPermissionProvider).canRead) {
      return const Failed(Failure.busy);
    }
    final lock = ref.read(trashWorkLockProvider);
    final owner = lock.acquire();
    if (owner == null) return const Failed(Failure.busy);
    ProviderSubscription<Object?>? scopeSubscription;
    Result<ResumeOutcome> result;
    try {
      // Home has no photo reader. Keep its access epoch alive for this operation.
      scopeSubscription = ref.listen(galleryReadScopeProvider, (_, _) {});
      final access = ref.read(galleryPermissionProvider);
      final scope = ref.read(galleryReadScopeProvider);
      bool current() =>
          ref.mounted &&
          ref.read(galleryPermissionProvider).canRead &&
          ref.read(galleryPermissionProvider).revision == access.revision &&
          identical(ref.read(galleryReadScopeProvider), scope);
      state = const SwipeWriteState(busy: true);
      final useCase = ref.read(resumeSessionProvider);
      result = missing == null
          ? await useCase(id, isCurrent: current)
          : await useCase.skipUnavailable(missing, isCurrent: current);
    } catch (_) {
      result = const Failed(Failure.storageUnavailable);
    } finally {
      scopeSubscription?.close();
      lock.release(owner);
    }
    if (!ref.mounted) return result;
    state = SwipeWriteState(
      failure: result is Failed<ResumeOutcome> ? result.failure : null,
    );
    ref.invalidate(swipeSnapshotProvider(id));
    ref.invalidate(undoTargetProvider(id));
    ref.invalidate(reviewPageProvider);
    ref.read(reviewEpochProvider.notifier).changed();
    ref.invalidate(savedSessionsPageProvider);
    if (result is Success<ResumeOutcome>) {
      ref.read(recentSessionProvider.notifier).remember(id);
    }
    return result;
  }
}

class _DecisionClock implements Clock {
  const _DecisionClock();
  @override
  DateTime now() => DateTime.now().toUtc();
}
