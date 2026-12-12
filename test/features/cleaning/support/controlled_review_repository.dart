import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';

class ControlledReviewRepository implements ReviewRepository {
  final commands = <ReviewCommand>[];
  final guards = <DecisionGuard>[];
  Future<Result<ReviewReceipt>> Function(ReviewCommand)? onEdit;
  @override
  Future<Result<ReviewReceipt>> edit(
    ReviewCommand command, {
    required DecisionGuard isCurrent,
  }) async {
    commands.add(command);
    guards.add(isCurrent);
    return onEdit == null
        ? Success(ReviewReceipt(eventId: command.eventId, changed: 1))
        : await onEdit!(command);
  }

  @override
  Future<Result<ReviewPage>> page(
    ReviewRequest request, {
    int limit = 50,
  }) async => Success(
    ReviewPage(
      summary: ReviewSummary(
        sessionId: request.sessionId,
        revision: 3,
        count: 0,
        knownBytes: 0,
        unknownSizes: 0,
        editable: true,
      ),
      items: [],
      hasMore: false,
    ),
  );
}
