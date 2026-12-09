import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/device_gallery_repository.dart';
import 'data/fake_gallery_repository.dart';
import 'domain/gallery_repository.dart';
import 'gallery_permission_providers.dart';

/// Explicit opt-in for development; unsupported platforms never impersonate
/// a device gallery. Tests/preview can override this provider.
final useFakeGalleryProvider = Provider<bool>((ref) => false);

final galleryRepositoryProvider = Provider.autoDispose<GalleryRepository>((
  ref,
) {
  final access = ref.watch(galleryPermissionProvider);
  var active = true;
  ref.onDispose(() => active = false);
  if (ref.watch(useFakeGalleryProvider)) return FakeGalleryRepository();
  return DeviceGalleryRepository(
    permissions: ref.watch(galleryPermissionGatewayProvider),
    isCurrent: () =>
        active &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        access.canRead &&
        ref.read(galleryPermissionProvider).revision == access.revision &&
        ref.read(galleryPermissionProvider).canRead,
  );
});
