import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/result.dart';
import 'application/gallery_permission_controller.dart';
import 'data/android_gallery_permission_gateway.dart';
import 'domain/gallery_permission_gateway.dart';

final galleryPermissionGatewayProvider = Provider<GalleryPermissionGateway>((
  ref,
) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return const _UnsupportedPermissionGateway();
  }
  return AndroidGalleryPermissionGateway();
});

final galleryPermissionProvider =
    NotifierProvider<GalleryPermissionController, GalleryPermissionViewState>(
      () => GalleryPermissionController(
        gatewayProvider: galleryPermissionGatewayProvider,
      ),
    );

final class _UnsupportedPermissionGateway implements GalleryPermissionGateway {
  const _UnsupportedPermissionGateway();

  @override
  Future<Result<GalleryPermissionAccess>> check() async =>
      const Success(GalleryPermissionAccess.unsupported());

  @override
  Future<Result<GalleryPermissionAccess>> request() => check();

  @override
  Future<Result<void>> openSettings() async =>
      const Failed(Failure.galleryUnavailable);

  @override
  Future<Result<void>> manageSelectedPhotos() async =>
      const Failed(Failure.galleryUnavailable);
}
