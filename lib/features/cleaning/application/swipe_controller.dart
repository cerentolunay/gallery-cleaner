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
  });
  final bool busy;
  final DecisionCommand? retry;
  final DecisionKey? committed;
  final Failure? failure;
  final UndoCommand? undoRetry;
  final bool undoing;
  final String? undoSessionId;
}

// Application lifetime, not card/provider-read lifetime: access changes, route
// replacement and thumbnail rebuilding cannot release an outstanding write.
final swipeControllerProvider =
    NotifierProvider<SwipeController, SwipeWriteState>(SwipeController.new);

class SwipeController extends Notifier<SwipeWriteState> {
  @override
  SwipeWriteState build() => const SwipeWriteState();

  Future<bool> decide(SessionPosition position, SwipeDecision decision) async {
    if (state.busy ||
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
}

class _DecisionClock implements Clock {
  const _DecisionClock();
  @override
  DateTime now() => DateTime.now().toUtc();
}
