import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../domain/gallery_repository.dart';
import '../gallery_permission_providers.dart';
import '../gallery_repository_providers.dart';

/// Album options share the same permission revision as photos. Riverpod
/// discards answers from an invalidated or disposed subscription.
final galleryAlbumsProvider = FutureProvider.autoDispose<List<GalleryAlbum>>((
  ref,
) async {
  final access = ref.watch(galleryPermissionProvider);
  if (!access.canRead) return const [];
  final repository = ref.watch(galleryRepositoryProvider);
  final subscription = repository.observeChanges().listen(
    (_) => ref.invalidateSelf(),
    onError: (Object _) {},
  );
  ref.onDispose(subscription.cancel);
  final result = await repository.listAlbums();
  if (result is! Success<List<GalleryAlbum>>) {
    throw StateError('Albums unavailable');
  }
  return List.unmodifiable(result.value);
});
