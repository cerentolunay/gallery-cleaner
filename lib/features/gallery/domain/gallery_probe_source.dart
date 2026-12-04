import 'dart:typed_data';

import '../../../core/result.dart';
import 'permission_state.dart';

/// Read-only, fixture-only port for ENG-05. Not the production gallery repository.
abstract interface class GalleryProbeSource {
  Future<Result<GalleryProbeSnapshot>> load({bool requestPermission = false});
}

final class GalleryProbePhoto {
  const GalleryProbePhoto({required this.fixtureId, this.thumbnail});

  /// Synthetic fixture label, never a platform media ID or file path.
  final String fixtureId;
  final Uint8List? thumbnail;
}

final class GalleryProbeSnapshot {
  GalleryProbeSnapshot({
    required this.permission,
    Iterable<GalleryProbePhoto> photos = const [],
  }) : photos = List.unmodifiable(photos);

  final PermissionState permission;
  final List<GalleryProbePhoto> photos;
}
