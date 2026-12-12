import '../../../core/result.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import 'decision_repository.dart';

typedef ReviewPageKey = ({String sessionId, int? after, int? revision});

final class ReviewItem {
  const ReviewItem(this.ordinal, this.media);
  final int ordinal;
  final MediaRef media;
}

final class ReviewPage {
  ReviewPage({
    required this.sessionId,
    required this.revision,
    required this.count,
    required this.knownBytes,
    required this.unknownSizes,
    required Iterable<ReviewItem> items,
    required this.nextAfter,
    required this.blocked,
    required this.hasRemainingPhotos,
  }) : items = List.unmodifiable(items);
  final String sessionId;
  final int revision, count, knownBytes, unknownSizes;
  final List<ReviewItem> items;
  final int? nextAfter;
  final bool blocked, hasRemainingPhotos;
}

enum ReviewEdit { remove, clear }

final class ReviewCommand {
  const ReviewCommand({
    required this.sessionId,
    required this.revision,
    required this.eventId,
    required this.edit,
    this.mediaId,
  });
  final String sessionId, eventId;
  final int revision;
  final ReviewEdit edit;
  final MediaId? mediaId;
  bool get valid =>
      sessionId.isNotEmpty &&
      revision >= 0 &&
      RegExp('^r1:$revision:[0-9a-f]{32}').stringMatch(eventId) == eventId &&
      (edit == ReviewEdit.remove ? mediaId != null : mediaId == null);
}

final class ReviewReceipt {
  const ReviewReceipt(this.eventId, this.affected);
  final String eventId;
  final int affected;
}

/// A revision-bound preview, never authority to invoke the system trash API.
final class ReviewSelection {
  ReviewSelection({
    required this.sessionId,
    required this.revision,
    required Iterable<MediaRef> items,
    required this.protectedCount,
    required this.missingCount,
  }) : items = List.unmodifiable(items);
  final String sessionId;
  final int revision, protectedCount, missingCount;
  final List<MediaRef> items;
}

abstract interface class ReviewRepository {
  Future<Result<ReviewPage>> page(ReviewPageKey key);
  Future<Result<ReviewReceipt>> edit(
    ReviewCommand command, {
    required DecisionGuard isCurrent,
  });
  Future<Result<ReviewSelection>> prepare(
    String sessionId,
    int revision, {
    required DecisionGuard isCurrent,
  });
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

abstract interface class ReviewGateway {
  Future<Result<void>> preview(ReviewSnapshot snapshot);
}
