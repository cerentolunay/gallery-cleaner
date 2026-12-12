import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/database_providers.dart';
import '../../core/clock.dart';
import '../../core/result.dart';
import '../gallery/application/gallery_read_scope.dart';
import '../gallery/gallery_permission_providers.dart';
import '../gallery/gallery_repository_providers.dart';
import 'application/review_controller.dart';
import 'data/drift_review_repository.dart';
import 'domain/review_repository.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => DriftReviewRepository(
    database: ref.watch(appDatabaseProvider),
    clock: const _ReviewClock(),
  ),
);
final reviewGatewayProvider = Provider<ReviewGateway>(
  (ref) => const PreviewOnlyReviewGateway(),
);
final reviewControllerProvider = Provider<ReviewController>(
  (ref) => ReviewController(
    repository: ref.watch(reviewRepositoryProvider),
    gallery: ref.watch(galleryRepositoryProvider),
    gateway: ref.watch(reviewGatewayProvider),
    newNonce: () {
      final random = Random.secure();
      return List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
    },
  ),
);
final reviewPageProvider = FutureProvider.autoDispose
    .family<ReviewPage?, ReviewRequest>((ref, request) async {
      final access = ref.watch(galleryPermissionProvider);
      final scope = ref.watch(galleryReadScopeProvider);
      if (!access.canRead) return null;
      final result = await ref
          .watch(reviewControllerProvider)
          .load(
            request,
            isCurrent: () =>
                ref.mounted &&
                ref.read(galleryPermissionProvider).canRead &&
                ref.read(galleryPermissionProvider).revision ==
                    access.revision &&
                identical(ref.read(galleryReadScopeProvider), scope),
          );
      if (result is Success<ReviewPage>) return result.value;
      throw StateError('Review unavailable');
    }, retry: (_, _) => null);

class _ReviewClock implements Clock {
  const _ReviewClock();
  @override
  DateTime now() => DateTime.now().toUtc();
}
