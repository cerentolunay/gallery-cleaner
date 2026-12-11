import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../../gallery/application/gallery_read_scope.dart';
import '../../gallery/domain/media_ref.dart';
import '../../gallery/gallery_permission_providers.dart';
import '../../gallery/gallery_repository_providers.dart';
import '../domain/session_repository.dart';
import '../domain/cleaning_session.dart';
import '../session_providers.dart';

/// Read-only projection; SessionPosition remains the canonical session source.
final class SwipeSnapshot {
  const SwipeSnapshot({required this.position, required this.photo});
  final SessionPosition position;
  // Fresh metadata, including favorite status; null means inaccessible.
  final MediaRef? photo;
}

typedef SwipePositionLookup =
    Future<Result<SessionPosition?>> Function(String id);
final swipePositionLookupProvider = Provider<SwipePositionLookup>(
  (ref) =>
      (id) => ref.read(sessionControllerProvider).position(id),
);

final swipeSnapshotProvider = FutureProvider.autoDispose
    .family<SwipeSnapshot?, String>((ref, id) async {
      final access = ref.watch(galleryPermissionProvider);
      ref.watch(galleryReadScopeProvider);
      final lookup = ref.watch(swipePositionLookupProvider);
      if (!access.canRead) return null;
      try {
        final result = await lookup(id);
        if (result is! Success<SessionPosition?>) {
          throw StateError('Unavailable');
        }
        final position = result.value;
        if (position == null) return null;
        if (position.session.id != id || position.total < 0) {
          throw StateError('Unavailable');
        }
        final ordinal = position.ordinal;
        if (![
              CleaningSessionStatus.active,
              CleaningSessionStatus.paused,
            ].contains(position.session.status) ||
            position.current == null ||
            ordinal == null ||
            ordinal < 0 ||
            ordinal >= position.total) {
          return SwipeSnapshot(position: position, photo: null);
        }
        final resolved = await ref
            .read(galleryRepositoryProvider)
            .resolve(position.current!.id);
        if (resolved is! Success<MediaRef?>) throw StateError('Unavailable');
        final photo = resolved.value;
        if (photo != null && photo.id != position.current!.id) {
          throw StateError('Unavailable');
        }
        return SwipeSnapshot(position: position, photo: photo);
      } catch (_) {
        // No private identifiers, native errors or database paths escape this port.
        throw StateError('Photo session unavailable');
      }
    }, retry: (_, _) => null);
