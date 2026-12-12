import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/review_controller.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'decision_fixture.dart';

class RecordingReviewGateway implements ReviewGateway {
  final snapshots = <ReviewSnapshot>[];
  Future<Result<void>> Function()? onPreview;
  @override
  Future<Result<void>> preview(ReviewSnapshot snapshot) async {
    snapshots.add(snapshot);
    return onPreview == null ? const Success(null) : await onPreview!();
  }
}

class ReviewFixture extends DecisionFixture {
  ReviewFixture({super.executor});
  final gateway = RecordingReviewGateway();
  late final review = DriftReviewRepository(database: db, clock: clock);
  late final controller = ReviewController(
    repository: review,
    gallery: gallery,
    gateway: gateway,
    newNonce: () => 'a' * 32,
  );
  Future<void> startReview() async {
    await start();
    for (var i = 0; i < 3; i++) {
      final result = await repository.record(
        command(
          await position(),
          decision: SwipeDecision.candidate,
          nonce: i + 1,
        ),
        isCurrent: () => true,
      );
      if (result is! Success) throw StateError('Synthetic decision failed');
    }
    await db.customStatement(
      'UPDATE media_ref SET bytes=(SELECT CASE ordinal '
      'WHEN 0 THEN 100 WHEN 1 THEN 200 ELSE NULL END FROM session_item WHERE media_id=media_ref.id)',
    );
  }

  Future<ReviewPage> page({
    int after = -1,
    int? revision,
    int limit = 50,
  }) async =>
      (await review.page((
                sessionId: 'decision-fixture-session',
                after: after,
                revision: revision,
              ), limit: limit)
              as Success<ReviewPage>)
          .value;
  Future<Result<ReviewReceipt>> edit(ReviewCommand command) =>
      review.edit(command, isCurrent: () => true);
}
