import '../../../core/result.dart';
import '../../gallery/domain/gallery_filter.dart';
import '../../gallery/domain/media_ref.dart';
import 'cleaning_session.dart';

/// Capability shared with navigation, without requiring decision/undo support.
abstract interface class SessionLifecycle {
  Future<Result<CleaningSession?>> load(String sessionId);
  Future<Result<CleaningSession>> pause(String sessionId);
  Future<Result<CleaningSession>> resume(String sessionId);
}

/// Cancellation is cooperative until the atomic snapshot commit wins.
final class SnapshotCancellation {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
}

/// Bounded projection: the persisted current item, never the whole snapshot.
final class SessionPosition {
  const SessionPosition({
    required this.session,
    required this.current,
    required this.ordinal,
    required this.total,
  });
  final CleaningSession session;
  final MediaRef? current;
  final int? ordinal;
  final int total;
}

enum SessionTransition { pause, resume, review, returnToActive }

abstract final class SessionTransitionPolicy {
  static CleaningSessionStatus? next(
    CleaningSessionStatus status,
    SessionTransition command,
  ) => switch ((status, command)) {
    (CleaningSessionStatus.active, SessionTransition.pause) ||
    (
      CleaningSessionStatus.paused,
      SessionTransition.pause,
    ) => CleaningSessionStatus.paused,
    (CleaningSessionStatus.paused, SessionTransition.resume) ||
    (CleaningSessionStatus.active, SessionTransition.resume) ||
    (
      CleaningSessionStatus.review,
      SessionTransition.returnToActive,
    ) => CleaningSessionStatus.active,
    (CleaningSessionStatus.active, SessionTransition.review) ||
    (CleaningSessionStatus.paused, SessionTransition.review) ||
    (CleaningSessionStatus.review, SessionTransition.review) ||
    (
      CleaningSessionStatus.review,
      SessionTransition.resume,
    ) => CleaningSessionStatus.review,
    _ => null,
  };
}

/// Metadata-only snapshot and lifecycle. Decisions belong to ENG-16/17.
abstract interface class SessionRepository {
  Future<Result<CleaningSession>> start(
    GalleryFilter filter, {
    SnapshotCancellation? cancellation,
    void Function(int prepared)? onProgress,
  });
  Future<Result<CleaningSession?>> load(String sessionId);
  Future<Result<SessionPosition?>> position(String sessionId);
  Future<Result<CleaningSession>> transition(
    String sessionId,
    SessionTransition command, {
    required int expectedRevision,
  });
}
