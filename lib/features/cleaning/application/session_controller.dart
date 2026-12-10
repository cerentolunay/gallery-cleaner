import '../../../core/result.dart';
import '../../gallery/domain/gallery_filter.dart';
import '../domain/cleaning_session.dart';
import '../domain/session_repository.dart';

/// Single application entry for session creation and lifecycle commands.
final class SessionController implements SessionLifecycle {
  const SessionController(this.repository);
  final SessionRepository repository;

  Future<Result<CleaningSession>> start(
    GalleryFilter filter, {
    SnapshotCancellation? cancellation,
    void Function(int prepared)? onProgress,
  }) => repository.start(
    filter,
    cancellation: cancellation,
    onProgress: onProgress,
  );

  @override
  Future<Result<CleaningSession?>> load(String id) => repository.load(id);

  Future<Result<SessionPosition?>> position(String id) =>
      repository.position(id);

  @override
  Future<Result<CleaningSession>> pause(String id) =>
      _transition(id, SessionTransition.pause);

  @override
  Future<Result<CleaningSession>> resume(String id) =>
      _transition(id, SessionTransition.resume);

  Future<Result<CleaningSession>> review(String id) =>
      _transition(id, SessionTransition.review);

  Future<Result<CleaningSession>> returnToActive(String id) =>
      _transition(id, SessionTransition.returnToActive);

  Future<Result<CleaningSession>> _transition(
    String id,
    SessionTransition command,
  ) async {
    final result = await repository.load(id);
    if (result case Failed(:final failure)) return Failed(failure);
    final session = (result as Success<CleaningSession?>).value;
    if (session == null) return const Failed(Failure.invalidSessionState);
    return repository.transition(
      id,
      command,
      expectedRevision: session.revision,
    );
  }
}
