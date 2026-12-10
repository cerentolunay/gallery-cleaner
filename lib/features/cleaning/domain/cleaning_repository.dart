import '../../../core/result.dart';
import '../../gallery/domain/gallery_filter.dart';
import '../../gallery/domain/media_id.dart';
import 'cleaning_session.dart';
import 'swipe_decision.dart';
import 'session_repository.dart';

abstract interface class CleaningRepository implements SessionLifecycle {
  Future<Result<CleaningSession>> start(GalleryFilter filter);
  @override
  Future<Result<CleaningSession?>> load(String sessionId);

  Future<Result<CleaningSession>> recordDecision({
    required String sessionId,
    required MediaId mediaId,
    required String eventId,
    required int revision,
    required SwipeDecision decision,
  });

  Future<Result<CleaningSession>> undo({
    required String sessionId,
    required String eventId,
    required int revision,
  });

  @override
  Future<Result<CleaningSession>> pause(String sessionId);
  @override
  Future<Result<CleaningSession>> resume(String sessionId);
}
