import 'package:photo_manager/photo_manager.dart' as pm;

import '../../../core/result.dart';
import '../domain/gallery_probe_source.dart';
import '../domain/permission_state.dart';

/// This prototype never loads the user's general gallery or original files.
final class PhotoManagerGalleryProbeSource implements GalleryProbeSource {
  static const fixtureAlbum = 'GalleryCleaner_ENG05_Fixtures';
  static const fixtureNames = {
    'eng05_fixture_1.png',
    'eng05_fixture_2.png',
    'eng05_fixture_3.png',
    'eng05_fixture_4.png',
    'eng05_fixture_5.png',
  };
  static const requestOption = pm.PermissionRequestOption(
    androidPermission: pm.AndroidPermission(
      type: pm.RequestType.image,
      mediaLocation: false,
    ),
  );

  @override
  Future<Result<GalleryProbeSnapshot>> load({
    bool requestPermission = false,
  }) async {
    try {
      // Disable plugin diagnostics before any media access.
      await pm.PhotoManager.setLog(false);
      final nativePermission = requestPermission
          ? await pm.PhotoManager.requestPermissionExtend(
              requestOption: requestOption,
            )
          : await pm.PhotoManager.getPermissionState(
              requestOption: requestOption,
            );
      final permission = switch (nativePermission) {
        pm.PermissionState.authorized => PermissionState.authorized,
        pm.PermissionState.limited => PermissionState.limited,
        pm.PermissionState.denied => PermissionState.denied,
        pm.PermissionState.restricted => PermissionState.restricted,
        pm.PermissionState.notDetermined => PermissionState.unknown,
      };
      if (permission != PermissionState.authorized &&
          permission != PermissionState.limited) {
        return Success(GalleryProbeSnapshot(permission: permission));
      }

      final albums = await pm.PhotoManager.getAssetPathList(
        type: pm.RequestType.image,
        hasAll: false,
      );
      final photos = <GalleryProbePhoto>[];
      for (final album in albums.where((a) => a.name == fixtureAlbum)) {
        // A bounded probe, not production pagination (ENG-09/11).
        final assets = await album.getAssetListPaged(page: 0, size: 50);
        for (final asset in assets) {
          if (photos.length == 5) break;
          final name = asset.title;
          if (asset.type != pm.AssetType.image ||
              !fixtureNames.contains(name) ||
              photos.any((p) => p.fixtureId == name)) {
            continue;
          }
          final thumbnail = await asset.thumbnailDataWithSize(
            const pm.ThumbnailSize(192, 192),
            quality: 75,
          );
          photos.add(GalleryProbePhoto(fixtureId: name!, thumbnail: thumbnail));
        }
        if (photos.length == 5) break;
      }
      // A permission change during loading must not leave old thumbnails visible.
      final latest = await pm.PhotoManager.getPermissionState(
        requestOption: requestOption,
      );
      if (latest != nativePermission) {
        return Success(
          GalleryProbeSnapshot(
            permission: switch (latest) {
              pm.PermissionState.authorized => PermissionState.authorized,
              pm.PermissionState.limited => PermissionState.limited,
              pm.PermissionState.denied => PermissionState.denied,
              pm.PermissionState.restricted => PermissionState.restricted,
              pm.PermissionState.notDetermined => PermissionState.unknown,
            },
          ),
        );
      }
      return Success(
        GalleryProbeSnapshot(permission: permission, photos: photos),
      );
    } catch (_) {
      // Native exception messages can contain media IDs and file paths.
      return const Failed(Failure.galleryUnavailable);
    }
  }
}
