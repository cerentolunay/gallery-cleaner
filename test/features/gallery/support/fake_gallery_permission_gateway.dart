import 'dart:collection';

import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

GalleryPermissionAccess accessFor(PermissionState permission) =>
    GalleryPermissionAccess(
      permission: permission,
      canOpenSettings: permission != PermissionState.restricted,
      canManageSelectedPhotos: permission == PermissionState.limited,
    );

class FakeGalleryPermissionGateway implements GalleryPermissionGateway {
  GalleryPermissionAccess access = accessFor(PermissionState.denied);
  final checks = Queue<Future<Result<GalleryPermissionAccess>>>();
  Future<Result<GalleryPermissionAccess>>? requestResult;
  Future<Result<void>>? settingsResult;
  Future<Result<void>>? manageResult;
  bool throwOnCheck = false;
  bool throwOnAction = false;
  int checkCalls = 0;
  int requestCalls = 0;
  int settingsCalls = 0;
  int manageCalls = 0;

  @override
  Future<Result<GalleryPermissionAccess>> check() {
    checkCalls++;
    if (throwOnCheck) throw StateError('private-native-detail');
    return checks.isEmpty
        ? Future.value(Success(access))
        : checks.removeFirst();
  }

  @override
  Future<Result<GalleryPermissionAccess>> request() {
    requestCalls++;
    if (throwOnAction) throw StateError('private-native-detail');
    return requestResult ?? Future.value(Success(access));
  }

  @override
  Future<Result<void>> openSettings() {
    settingsCalls++;
    if (throwOnAction) throw StateError('private-native-detail');
    return settingsResult ?? Future.value(const Success(null));
  }

  @override
  Future<Result<void>> manageSelectedPhotos() {
    manageCalls++;
    if (throwOnAction) throw StateError('private-native-detail');
    return manageResult ?? Future.value(const Success(null));
  }
}
