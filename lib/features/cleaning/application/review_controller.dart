import '../../gallery/domain/media_ref.dart';
import '../../gallery/domain/media_id.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/database_providers.dart';
import '../../../core/clock.dart';
import '../../../core/result.dart';
import '../../gallery/application/gallery_read_scope.dart';
import '../../gallery/gallery_permission_providers.dart';
import '../../gallery/gallery_repository_providers.dart';
import '../data/drift_review_repository.dart';
import '../domain/review_repository.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => DriftReviewRepository(
    database: ref.watch(appDatabaseProvider),
    gallery: ref.watch(galleryRepositoryProvider),
    clock: const _Clock(),
  ),
);

class ReviewEpoch extends Notifier<int> {
  @override
  int build() => 0;
  void changed() => state++;
}

final reviewEpochProvider = NotifierProvider<ReviewEpoch, int>(ReviewEpoch.new);

final reviewPageProvider = FutureProvider.autoDispose
    .family<ReviewPage?, ReviewPageKey>((ref, key) async {
      if (!ref.watch(galleryPermissionProvider).canRead) return null;
      ref.watch(galleryReadScopeProvider);
      ref.watch(reviewEpochProvider);
      final result = await ref.watch(reviewRepositoryProvider).page(key);
      if (result is Success<ReviewPage>) return result.value;
      throw StateError('Review unavailable');
    }, retry: (_, _) => null);

/// Only metadata is frozen here; ENG-21 must revalidate before native dispatch.
final reviewGatewayProvider = Provider<ReviewGateway>(
  (ref) => const PreviewOnlyReviewGateway(),
);

class PreviewOnlyReviewGateway implements ReviewGateway {
  const PreviewOnlyReviewGateway();
  @override
  Future<Result<void>> preview(ReviewSnapshot snapshot) async =>
      const Success(null);
}

ReviewSnapshot executionSnapshot(ReviewSelection selection) => ReviewSnapshot(
  sessionId: selection.sessionId,
  revision: selection.revision,
  media: selection.items.map((item) => item.id).toList(),
  knownBytes: selection.items.fold(0, (sum, item) => sum + (item.bytes ?? 0)),
  unknownSizes: selection.items.where((item) => item.bytes == null).length,
);

final reviewControllerProvider = Provider<ReviewController>(
  (ref) => ReviewController(ref),
);

class ReviewController {
  const ReviewController(this.ref);
  final Ref ref;
  Future<Result<ReviewSelection>> prepare(String id, int revision) async {
    final access = ref.read(galleryPermissionProvider);
    final scope = ref.read(galleryReadScopeProvider);
    final epoch = ref.read(reviewEpochProvider);
    bool current() =>
        ref.mounted &&
        access.canRead &&
        ref.read(galleryPermissionProvider).canRead &&
        ref.read(galleryPermissionProvider).revision == access.revision &&
        identical(scope, ref.read(galleryReadScopeProvider)) &&
        epoch == ref.read(reviewEpochProvider);
    if (!current()) return const Failed(Failure.galleryUnavailable);
    final result = await ref
        .read(reviewRepositoryProvider)
        .prepare(id, revision, isCurrent: current);
    if (result is! Success<ReviewSelection>) return result;
    final preview = await ref
        .read(reviewGatewayProvider)
        .preview(executionSnapshot(result.value));
    if (!current()) return const Failed(Failure.galleryUnavailable);
    return preview is Success<void>
        ? result
        : Failed((preview as Failed<void>).failure);
  }
}

class _Clock implements Clock {
  const _Clock();
  @override
  DateTime now() => DateTime.now().toUtc();
}

final reviewMediaProvider = FutureProvider.autoDispose
    .family<MediaRef?, MediaId>((ref, id) async {
      if (!ref.watch(galleryPermissionProvider).canRead) return null;
      ref.watch(galleryReadScopeProvider);
      final result = await ref.watch(galleryRepositoryProvider).resolve(id);
      if (result is Success<MediaRef?> &&
          (result.value == null || result.value!.id == id)) {
        return result.value;
      }
      throw StateError('Photo unavailable');
    }, retry: (_, _) => null);
