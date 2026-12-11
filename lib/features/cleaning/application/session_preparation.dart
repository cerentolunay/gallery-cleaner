import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../../gallery/domain/gallery_filter.dart';
import '../../gallery/gallery_permission_providers.dart';
import '../domain/cleaning_session.dart';
import '../domain/session_repository.dart';
import '../session_providers.dart';
import 'recent_session.dart';

enum SessionPreparationStatus { idle, preparing, cancelling, failed, created }

final class SessionPreparationState {
  const SessionPreparationState({
    this.status = SessionPreparationStatus.idle,
    this.prepared = 0,
    this.failure,
    this.session,
  });
  final SessionPreparationStatus status;
  final int prepared;
  final Failure? failure;
  final CleaningSession? session;
  bool get busy =>
      status == SessionPreparationStatus.preparing ||
      status == SessionPreparationStatus.cancelling;
}

final sessionPreparationProvider =
    NotifierProvider.autoDispose<SessionPreparation, SessionPreparationState>(
      SessionPreparation.new,
    );

class SessionPreparation extends Notifier<SessionPreparationState> {
  SnapshotCancellation? _cancellation;
  Future<CleaningSession?>? _pending;

  @override
  SessionPreparationState build() {
    ref.onDispose(() => _cancellation?.cancel());
    ref.listen(galleryPermissionProvider, (before, after) {
      if (!after.canRead || before?.revision != after.revision) {
        _cancellation?.cancel();
      }
    });
    return const SessionPreparationState();
  }

  Future<CleaningSession?> start(GalleryFilter filter) {
    if (state.busy) return _pending!;
    final cancellation = SnapshotCancellation();
    _cancellation = cancellation;
    state = const SessionPreparationState(
      status: SessionPreparationStatus.preparing,
    );
    return _pending = _start(filter, cancellation);
  }

  Future<CleaningSession?> _start(
    GalleryFilter filter,
    SnapshotCancellation cancellation,
  ) async {
    Result<CleaningSession> result;
    try {
      if (!ref.read(galleryPermissionProvider).canRead) {
        result = const Failed(Failure.galleryUnavailable);
      } else {
        result = await ref
            .read(sessionControllerProvider)
            .start(
              filter,
              cancellation: cancellation,
              onProgress: (prepared) {
                if (!ref.mounted || !identical(_cancellation, cancellation)) {
                  return;
                }
                state = SessionPreparationState(
                  status: cancellation.isCancelled
                      ? SessionPreparationStatus.cancelling
                      : SessionPreparationStatus.preparing,
                  prepared: prepared,
                );
              },
            );
      }
    } catch (_) {
      result = const Failed(Failure.storageUnavailable);
    }
    final session = result is Success<CleaningSession> ? result.value : null;
    if (!ref.mounted || !identical(_cancellation, cancellation)) return session;
    if (session != null) {
      ref.read(recentSessionProvider.notifier).remember(session.id);
      state = SessionPreparationState(
        status: SessionPreparationStatus.created,
        session: session,
      );
    } else {
      final failure = (result as Failed<CleaningSession>).failure;
      state = SessionPreparationState(
        status: failure == Failure.cancelled
            ? SessionPreparationStatus.idle
            : SessionPreparationStatus.failed,
        failure: failure == Failure.cancelled ? null : failure,
      );
    }
    return session;
  }

  /// Wait for rollback/commit before leaving; a committed session wins the race.
  Future<CleaningSession?> cancelAndWait() async {
    if (!state.busy) return state.session;
    _cancellation?.cancel();
    state = SessionPreparationState(
      status: SessionPreparationStatus.cancelling,
      prepared: state.prepared,
    );
    return _pending;
  }

  /// The view can cancel immediately when removed, before provider disposal.
  void cancel() => _cancellation?.cancel();
}
