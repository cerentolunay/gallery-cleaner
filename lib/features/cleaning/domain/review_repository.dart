import '../../../core/result.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import 'decision_repository.dart';

typedef ReviewRequest = ({String sessionId, int after, int? revision});

final class ReviewSummary {
  const ReviewSummary({
    required this.sessionId,
    required this.revision,
    required this.count,
    required this.knownBytes,
    required this.unknownSizes,
    required this.editable,
  });
  final String sessionId;
  final int revision, count, knownBytes, unknownSizes;
  final bool editable;
}

final class ReviewItem {
  const ReviewItem({required this.ordinal, required this.stored, this.current});
  final int ordinal;
  final MediaRef stored;
  final MediaRef? current;
  bool get eligible => current?.isFavorite == false;
}

final class ReviewPage {
  ReviewPage({
    required this.summary,
    required List<ReviewItem> items,
    required this.hasMore,
  }) : items = List.unmodifiable(items);
  final ReviewSummary summary;
  final List<ReviewItem> items;
  final bool hasMore;
}

/// Null mediaId clears all current candidates; neither form adds candidates.
final class ReviewCommand {
  const ReviewCommand({
    required this.sessionId,
    required this.eventId,
    required this.revision,
    this.mediaId,
  });
  final String sessionId, eventId;
  final int revision;
  final MediaId? mediaId;
  bool get valid =>
      sessionId.isNotEmpty &&
      revision >= 0 &&
      RegExp('^r1:$revision:[0-9a-f]{32}\$').hasMatch(eventId);
}

final class ReviewReceipt {
  const ReviewReceipt({required this.eventId, required this.changed});
  final String eventId;
  final int changed;
}

/// Immutable preview input only. It is not a native operation/journal entry.
final class ReviewSnapshot {
  ReviewSnapshot({
    required this.sessionId,
    required this.revision,
    required List<MediaId> media,
    required this.knownBytes,
    required this.unknownSizes,
  }) : media = List.unmodifiable(media);
  final String sessionId;
  final int revision, knownBytes, unknownSizes;
  final List<MediaId> media;
}

abstract interface class ReviewRepository {
  Future<Result<ReviewPage>> page(ReviewRequest request, {int limit = 50});
  Future<Result<ReviewReceipt>> edit(
    ReviewCommand command, {
    required DecisionGuard isCurrent,
  });
}

abstract interface class ReviewGateway {
  Future<Result<void>> preview(ReviewSnapshot snapshot);
}
