import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';

final reviewPhoto = MediaRef(
  id: MediaId(platform: MediaPlatform.android, nativeId: 'synthetic-review'),
  isFavorite: false,
);

class ControlledReviewRepository implements ReviewRepository {
  final commands = <ReviewCommand>[];
  final guards = <DecisionGuard>[];
  Future<Result<ReviewReceipt>> Function(ReviewCommand)? onEdit;
  int count = 1;
  bool blocked = false;
  @override
  Future<Result<ReviewPage>> page(ReviewPageKey key) async => Success(
    ReviewPage(
      sessionId: key.sessionId,
      revision: 2,
      count: count,
      knownBytes: 0,
      unknownSizes: count,
      items: const [],
      nextAfter: null,
      blocked: blocked,
      hasRemainingPhotos: false,
    ),
  );
  @override
  Future<Result<ReviewReceipt>> edit(
    ReviewCommand command, {
    required DecisionGuard isCurrent,
  }) async {
    commands.add(command);
    guards.add(isCurrent);
    return onEdit != null
        ? onEdit!(command)
        : Success(ReviewReceipt(command.eventId, 1));
  }

  @override
  Future<Result<ReviewSelection>> prepare(
    String sessionId,
    int revision, {
    required DecisionGuard isCurrent,
  }) async => isCurrent()
      ? Success(
          ReviewSelection(
            sessionId: sessionId,
            revision: revision,
            items: count == 0 ? [] : [reviewPhoto],
            protectedCount: 0,
            missingCount: 0,
          ),
        )
      : const Failed(Failure.galleryUnavailable);
}
