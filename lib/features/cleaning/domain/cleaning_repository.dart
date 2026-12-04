import '../../../core/result.dart';
import '../../gallery/domain/gallery_filter.dart';
import '../../gallery/domain/media_id.dart';
import 'cleaning_session.dart';
import 'swipe_decision.dart';

abstract interface class CleaningRepository {
  Future<Result<CleaningSession>> start(GalleryFilter filter);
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

  Future<Result<CleaningSession>> pause(String sessionId);
  Future<Result<CleaningSession>> resume(String sessionId);
}
