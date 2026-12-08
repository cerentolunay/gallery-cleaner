import 'package:photo_manager/photo_manager.dart' as pm;

import '../../../core/result.dart';
import '../domain/gallery_permission_gateway.dart';
import '../domain/permission_state.dart';

/// Android only. The composition root keeps other platforms unsupported.
final class AndroidGalleryPermissionGateway
    implements GalleryPermissionGateway {
  AndroidGalleryPermissionGateway({
    Future<void> Function({pm.RequestType type})? limitedPicker,
  }) : _limitedPicker = limitedPicker ?? pm.PhotoManager.presentLimited;

  // The pinned plugin uses dart:io Platform for this one API. Injecting the
  // picker permits Windows unit tests without pretending to run Android UI.
  final Future<void> Function({pm.RequestType type}) _limitedPicker;

  static const option = pm.PermissionRequestOption(
    androidPermission: pm.AndroidPermission(
      type: pm.RequestType.image,
      mediaLocation: false,
    ),
  );

  GalleryPermissionAccess _map(pm.PermissionState value) {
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
      // In pinned photo_manager 3.12.0, Android limited is supplied by
      // its API 34+ permission delegate. No version guessing or new package.
      canManageSelectedPhotos: permission == PermissionState.limited,
    );
  }

  Future<GalleryPermissionAccess> _read() async {
    await pm.PhotoManager.setLog(false);
    return _map(
      await pm.PhotoManager.getPermissionState(requestOption: option),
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
      if (current.permission != PermissionState.unknown &&
          current.permission != PermissionState.denied) {
        return Success(current);
      }
      return Success(
        _map(
          await pm.PhotoManager.requestPermissionExtend(requestOption: option),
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
      final current = await _read();
      if (!current.canManageSelectedPhotos) {
        return const Failed(Failure.galleryUnavailable);
      }
      await _limitedPicker(type: pm.RequestType.image);
      return const Success(null);
    } catch (_) {
      return const Failed(Failure.galleryUnavailable);
    }
  }
}
