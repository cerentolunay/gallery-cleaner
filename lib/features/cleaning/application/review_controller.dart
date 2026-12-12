import '../../../core/result.dart';
import '../../gallery/domain/gallery_repository.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import '../domain/decision_repository.dart';
import '../domain/review_repository.dart';

final class ReviewController {
  const ReviewController({
    required this.repository,
    required this.gallery,
    required this.gateway,
    required this.newNonce,
  });
  final ReviewRepository repository;
  final GalleryRepository gallery;
  final ReviewGateway gateway;
  final String Function() newNonce;

  ReviewCommand command(ReviewSummary summary, {MediaId? mediaId}) =>
      ReviewCommand(
        sessionId: summary.sessionId,
        revision: summary.revision,
        eventId: 'r1:${summary.revision}:${newNonce()}',
        mediaId: mediaId,
      );

  Future<Result<ReviewPage>> load(
    ReviewRequest request, {
    DecisionGuard? isCurrent,
  }) async {
    try {
      if (isCurrent != null && !isCurrent()) {
        return const Failed(Failure.galleryUnavailable);
      }
      final result = await repository.page(request);
      if (result is! Success<ReviewPage>) return result;
      final page = result.value;
      final items = <ReviewItem>[];
      for (final item in page.items) {
        if (isCurrent != null && !isCurrent()) {
          return const Failed(Failure.galleryUnavailable);
        }
        final resolved = await gallery.resolve(item.stored.id);
        if (isCurrent != null && !isCurrent()) {
          return const Failed(Failure.galleryUnavailable);
        }
        final media = resolved is Success<MediaRef?> ? resolved.value : null;
        items.add(
          ReviewItem(
            ordinal: item.ordinal,
            stored: item.stored,
            current: media?.id == item.stored.id ? media : null,
          ),
        );
      }
      return Success(
        ReviewPage(summary: page.summary, items: items, hasMore: page.hasMore),
      );
    } catch (_) {
      return const Failed(Failure.galleryUnavailable);
    }
  }

  Future<Result<ReviewReceipt>> edit(
    ReviewCommand command, {
    required DecisionGuard isCurrent,
  }) => repository.edit(command, isCurrent: isCurrent);

  Future<Result<ReviewSnapshot>> prepare(
    ReviewSummary summary, {
    required DecisionGuard isCurrent,
  }) async {
    if (summary.count == 0) return const Failed(Failure.emptySelection);
    try {
      final media = <MediaId>[];
      var after = -1, bytes = 0, unknown = 0;
      while (true) {
        if (!isCurrent()) return const Failed(Failure.galleryUnavailable);
        final result = await repository.page((
          sessionId: summary.sessionId,
          after: after,
          revision: summary.revision,
        ));
        if (result is Failed<ReviewPage>) return Failed(result.failure);
        final page = (result as Success<ReviewPage>).value;
        if (!page.summary.editable) return const Failed(Failure.busy);
        for (final item in page.items) {
          final resolved = await gallery.resolve(item.stored.id);
          if (!isCurrent()) return const Failed(Failure.galleryUnavailable);
          if (resolved is! Success<MediaRef?> ||
              resolved.value == null ||
              resolved.value!.id != item.stored.id) {
            return const Failed(Failure.galleryUnavailable);
          }
          final value = resolved.value!;
          if (value.isFavorite != false) {
            return const Failed(Failure.favoriteProtected);
          }
          media.add(value.id);
          if (value.bytes == null || value.bytes! < 0) {
            unknown++;
          } else {
            bytes += value.bytes!;
          }
          after = item.ordinal;
        }
        if (!page.hasMore) break;
        if (page.items.isEmpty) return const Failed(Failure.invalidCursor);
      }
      if (media.length != summary.count) {
        return const Failed(Failure.staleRevision);
      }
      final checked = await repository.page((
        sessionId: summary.sessionId,
        after: -1,
        revision: summary.revision,
      ), limit: 1);
      if (checked is Failed<ReviewPage>) return Failed(checked.failure);
      if (!(checked as Success<ReviewPage>).value.summary.editable) {
        return const Failed(Failure.busy);
      }
      if (!isCurrent()) return const Failed(Failure.galleryUnavailable);
      final snapshot = ReviewSnapshot(
        sessionId: summary.sessionId,
        revision: summary.revision,
        media: media,
        knownBytes: bytes,
        unknownSizes: unknown,
      );
      final result = await gateway.preview(snapshot);
      if (!isCurrent()) return const Failed(Failure.galleryUnavailable);
      return result is Success<void>
          ? Success(snapshot)
          : Failed((result as Failed<void>).failure);
    } catch (_) {
      return const Failed(Failure.galleryUnavailable);
    }
  }
}

/// ENG-18 only prepares a read-only preview. No native execution capability.
final class PreviewOnlyReviewGateway implements ReviewGateway {
  const PreviewOnlyReviewGateway();
  @override
  Future<Result<void>> preview(ReviewSnapshot snapshot) async =>
      const Success(null);
}
