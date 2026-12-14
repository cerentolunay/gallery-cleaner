import 'package:photo_manager/photo_manager.dart' as pm;

import '../../../core/result.dart';
import '../domain/gallery_permission_gateway.dart';
import '../domain/permission_state.dart';

/// Used by the iOS permission probe until device acceptance.
final class IosGalleryPermissionGateway implements GalleryPermissionGateway {
  IosGalleryPermissionGateway({Future<void> Function()? limitedPicker})
    : _limitedPicker = limitedPicker ?? _presentLimited;

  static const _option = pm.PermissionRequestOption(
    iosAccessLevel: pm.IosAccessLevel.readWrite,
  );

  final Future<void> Function() _limitedPicker;

  static Future<void> _presentLimited() =>
      pm.PhotoManager.presentLimited(type: pm.RequestType.image);

  static GalleryPermissionAccess _map(pm.PermissionState value) {
    final permission = switch (value) {
      pm.PermissionState.notDetermined => PermissionState.unknown,
      pm.PermissionState.authorized => PermissionState.authorized,
      pm.PermissionState.limited => PermissionState.limited,
      pm.PermissionState.denied => PermissionState.denied,
      pm.PermissionState.restricted => PermissionState.restricted,
    };
    return GalleryPermissionAccess(
      permission: permission,
      canOpenSettings: permission != PermissionState.restricted,
      canManageSelectedPhotos: permission == PermissionState.limited,
    );
  }

  Future<GalleryPermissionAccess> _read() async {
    await pm.PhotoManager.setLog(false);
    return _map(
      await pm.PhotoManager.getPermissionState(requestOption: _option),
    );
  }

  @override
  Future<Result<GalleryPermissionAccess>> check() async {
    try {
      return Success(await _read());
    } catch (_) {
      return const Failed(Failure.galleryUnavailable);
    }
  }

  @override
  Future<Result<GalleryPermissionAccess>> request() async {
    try {
      final current = await _read();
      if (current.permission != PermissionState.unknown) {
        return Success(current);
      }
      return Success(
        _map(
          await pm.PhotoManager.requestPermissionExtend(requestOption: _option),
        ),
      );
    } catch (_) {
      return const Failed(Failure.galleryUnavailable);
    }
  }

  @override
  Future<Result<void>> openSettings() async {
    try {
      await pm.PhotoManager.setLog(false);
      await pm.PhotoManager.openSetting();
      return const Success(null);
    } catch (_) {
      return const Failed(Failure.galleryUnavailable);
    }
  }

  @override
  Future<Result<void>> manageSelectedPhotos() async {
    try {
      if (!(await _read()).canManageSelectedPhotos) {
        return const Failed(Failure.galleryUnavailable);
      }
      await _limitedPicker();
      return const Success(null);
    } catch (_) {
      return const Failed(Failure.galleryUnavailable);
    }
  }
}
