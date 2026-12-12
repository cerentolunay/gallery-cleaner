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
import '../domain/decision_repository.dart';
import '../domain/session_repository.dart';
import '../domain/swipe_decision.dart';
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
  });
  final bool busy;
  final DecisionCommand? retry;
  final DecisionKey? committed;
  final Failure? failure;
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
    }
    return false;
  }
}

class _DecisionClock implements Clock {
  const _DecisionClock();
  @override
  DateTime now() => DateTime.now().toUtc();
}
