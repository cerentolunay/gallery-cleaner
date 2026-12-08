import '../../../core/result.dart';
import 'permission_state.dart';

/// Permission metadata only; no media identity, path, or thumbnail.
final class GalleryPermissionAccess {
  const GalleryPermissionAccess({
    required this.permission,
    this.supported = true,
    this.canOpenSettings = false,
    this.canManageSelectedPhotos = false,
  });

  const GalleryPermissionAccess.unsupported()
    : permission = PermissionState.unknown,
      supported = false,
      canOpenSettings = false,
      canManageSelectedPhotos = false;

  final PermissionState permission;
  final bool supported;
  final bool canOpenSettings;
  final bool canManageSelectedPhotos;

  bool get hasAccess =>
      supported &&
      (permission == PermissionState.authorized ||
          permission == PermissionState.limited);
}

/// Split from gallery reads so permission checks never enumerate media.
/// ENG-09 can compose this port into the existing GalleryRepository contract.
abstract interface class GalleryPermissionGateway {
  Future<Result<GalleryPermissionAccess>> check();
  Future<Result<GalleryPermissionAccess>> request();
  Future<Result<void>> openSettings();
  Future<Result<void>> manageSelectedPhotos();
}
