import 'dart:async';
import 'dart:typed_data';

import 'package:photo_manager/photo_manager.dart' as pm;

import '../../../core/result.dart';
import '../domain/asset_page.dart';
import '../domain/gallery_filter.dart';
import '../domain/gallery_permission_gateway.dart';
import '../domain/gallery_repository.dart';
import '../domain/media_id.dart';
import '../domain/media_ref.dart';
import '../domain/permission_state.dart';

/// Android read adapter for photo_manager 3.12.0, scoped to one access revision.
/// Never opens original files or infers physical volumes from file paths.
final class DeviceGalleryRepository implements GalleryRepository {
  DeviceGalleryRepository({required this.permissions, required this.isCurrent});

  final GalleryPermissionGateway permissions;
  final bool Function() isCurrent;
  static const _batchSize = 50;
  Future<int?>? _sdkVersion;
  final _boundaries = <({GalleryFilter filter, MediaId id}), MediaRef>{};
  Future<int?> _sdk() =>
      _sdkVersion ??= pm.PhotoManager.systemVersion().then(int.tryParse);

  // Matches CursorExtensions.toAssetEntity in the pinned Android plugin.
  // The plugin falls back to DATE_ADDED when DATE_TAKEN is unavailable.
  static const _date =
      '(CASE WHEN datetaken / 1000 != 0 THEN datetaken / 1000 '
      'ELSE date_added END)';

  static MediaRef? mapAsset(
    pm.AssetEntity asset, {
    required bool supportsFavorites,
  }) {
    if (asset.type != pm.AssetType.image ||
        asset.isTrashed ||
        !RegExp(r'^[1-9][0-9]*$').hasMatch(asset.id)) {
      return null;
    }
    final seconds = asset.createDateSecond;
    return MediaRef(
      id: MediaId(
        platform: MediaPlatform.android,
        nativeId: asset.id,
        // Plugin queries MediaStore.Images.Media.EXTERNAL_CONTENT_URI.
        // This is Android's aggregate collection, not a physical volume.
        volume: 'external',
      ),
      capturedAt: seconds != null && seconds > 0
          ? DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true)
          : null,
      width: asset.width > 0 ? asset.width : null,
      height: asset.height > 0 ? asset.height : null,
      // IS_FAVORITE is supported from Android API 30.
      isFavorite: supportsFavorites ? asset.isFavorite : null,
      // No fileSize/file/originBytes call for gallery enumeration.
    );
  }

  bool _validId(MediaId id) =>
      id.platform == MediaPlatform.android &&
      id.volume == 'external' &&
      RegExp(r'^[1-9][0-9]*$').hasMatch(id.nativeId);

  Future<bool> _hasAccess() async {
    if (!isCurrent()) return false;
    final result = await permissions.check();
    return isCurrent() &&
        result is Success<GalleryPermissionAccess> &&
        result.value.hasAccess;
  }

  Future<Result<T>> _read<T>(Future<T> Function() action) async {
    try {
      if (!await _hasAccess()) return const Failed(Failure.galleryUnavailable);
      final value = await action();
      // Revocation, limited reselection, or a background transition invalidates
      // results even if native IO cannot be cancelled.
      if (!await _hasAccess()) return const Failed(Failure.galleryUnavailable);
      return Success(value);
    } on _InvalidGalleryCursor {
      return const Failed(Failure.invalidCursor);
    } catch (_) {
      // Native error text may contain identifiers, paths or personal metadata.
      return const Failed(Failure.galleryUnavailable);
    }
  }

  @override
  Future<Result<PermissionState>> permission() async {
    final result = await permissions.check();
    return switch (result) {
      Success<GalleryPermissionAccess>(:final value) => Success(
        value.permission,
      ),
      Failed<GalleryPermissionAccess>(:final failure) => Failed(failure),
    };
  }

  @override
  Future<Result<PermissionState>> requestPermission() async {
    final result = await permissions.request();
    return switch (result) {
      Success<GalleryPermissionAccess>(:final value) => Success(
        value.permission,
      ),
      Failed<GalleryPermissionAccess>(:final failure) => Failed(failure),
    };
  }

  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() => _read(() async {
    final sdk = await _sdk();
    if (sdk == null || !isCurrent()) {
      throw StateError('Access revision expired');
    }
    final albums = await pm.PhotoManager.getAssetPathList(
      type: pm.RequestType.image,
      hasAll: true,
      filterOption: pm.CustomFilter.sql(
        where: 'media_type = 1${sdk >= 30 ? ' AND is_trashed = 0' : ''}',
      ),
    );
    final summaries = <GalleryAlbum>[];
    for (final album in albums) {
      if (!isCurrent()) throw StateError('Access revision expired');
      // photo_manager 3.12.0 resolves a native COUNT, without asset enumeration.
      final count = await album.assetCountAsync;
      if (!isCurrent()) throw StateError('Access revision expired');
      summaries.add(
        GalleryAlbum(
          id: album.id,
          name: album.name,
          assetCount: count >= 0 ? count : null,
          isAll: album.isAll,
        ),
      );
    }
    return List.unmodifiable(summaries);
  });

  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) async {
    if (limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'Must be positive');
    }
    if (cursor != null && !_validId(cursor)) {
      return const Failed(Failure.invalidCursor);
    }
    if (cursor == null) _boundaries.clear();
    final boundary = cursor == null
        ? null
        : _boundaries[(filter: filter, id: cursor)];
    var cursorFound = cursor == null || boundary != null;
    final result = await _read(() async {
      final sdk = await _sdk();
      if (!isCurrent()) throw StateError('Access revision expired');
      if (sdk == null) throw StateError('Android version unavailable');
      final date = sdk >= 29 ? _date : 'date_added';
      final clauses = <String>[
        'media_type = 1',
        if (sdk >= 30) 'is_trashed = 0',
      ];
      final start = filter.startInclusive;
      final end = filter.endExclusive;
      if (start != null) {
        clauses.add(
          '$date >= ${(start.microsecondsSinceEpoch / 1000000).ceil()}',
        );
      }
      if (end != null) {
        clauses.add('$date < ${(end.microsecondsSinceEpoch / 1000000).ceil()}');
      }
      final orderedDate = 'CASE WHEN $date > 0 THEN $date ELSE NULL END';
      if (boundary != null) {
        // Produced cursors use a bounded keyset checkpoint. The native query
        // starts after the boundary rather than rescanning earlier pages.
        final asset = await pm.AssetEntity.fromId(boundary.id.nativeId);
        final current = asset == null
            ? null
            : mapAsset(asset, supportsFavorites: sdk >= 30);
        if (current == null || current.capturedAt != boundary.capturedAt) {
          throw const _InvalidGalleryCursor();
        }
        if (!isCurrent()) throw StateError('Access revision expired');
        final idAfter = "CAST(_id AS TEXT) > '${boundary.id.nativeId}'";
        final capturedAt = boundary.capturedAt;
        clauses.add(
          capturedAt == null
              ? '($orderedDate IS NULL AND $idAfter)'
              : '($orderedDate < ${capturedAt.millisecondsSinceEpoch ~/ 1000} '
                    'OR $orderedDate IS NULL OR '
                    '($orderedDate = ${capturedAt.millisecondsSinceEpoch ~/ 1000} AND $idAfter))',
        );
      }
      final albums = await pm.PhotoManager.getAssetPathList(
        type: pm.RequestType.image,
        onlyAll: filter.albumId == null,
        hasAll: filter.albumId == null,
        filterOption: pm.CustomFilter.sql(
          where: clauses.join(' AND '),
          orderBy: [
            pm.OrderByItem.desc(orderedDate),
            pm.OrderByItem.asc('CAST(_id AS TEXT)'),
          ],
        ),
      );
      final album = albums
          .where(
            (album) => filter.albumId == null
                ? album.isAll
                : album.id == filter.albumId,
          )
          .firstOrNull;
      if (album == null) return AssetPage(items: const []);
      final items = <MediaRef>[];
      if (!isCurrent()) throw StateError('Access revision expired');
      final count = await album.assetCountAsync;
      // Unknown/external cursors retain the validated fallback scan. Normal
      // sequential paging uses the keyset clause and starts at native page 0.
      for (var page = 0; page * _batchSize < count; page++) {
        if (!isCurrent()) throw StateError('Access revision expired');
        final assets = await album.getAssetListPaged(
          page: page,
          size: _batchSize,
        );
        for (final asset in assets) {
          final media = mapAsset(asset, supportsFavorites: sdk >= 30);
          if (media == null || !filter.matchesCaptureTime(media.capturedAt)) {
            continue;
          }
          if (!cursorFound) {
            if (media.id == cursor) cursorFound = true;
            continue;
          }
          items.add(media);
          if (items.length > limit) {
            return AssetPage(
              items: items.take(limit),
              nextCursor: items[limit - 1].id,
            );
          }
        }
      }
      return AssetPage(items: items);
    });
    if (result is Success<AssetPage> && !cursorFound) {
      return const Failed(Failure.invalidCursor);
    }
    if (result case Success<AssetPage>(:final value)) {
      final next = value.nextCursor;
      if (next != null) {
        final key = (filter: filter, id: next);
        _boundaries.remove(key);
        _boundaries[key] = value.items.last;
        while (_boundaries.length > 16) {
          _boundaries.remove(_boundaries.keys.first);
        }
      }
    }
    return result;
  }

  @override
  Future<Result<MediaRef?>> resolve(MediaId id) {
    if (!_validId(id)) return Future.value(const Success(null));
    return _read(() async {
      final asset = await pm.AssetEntity.fromId(id.nativeId);
      return asset == null
          ? null
          : mapAsset(asset, supportsFavorites: (await _sdk() ?? 0) >= 30);
    });
  }

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) {
    if (size < 1 || size > 2048) {
      throw ArgumentError.value(size, 'size', 'Must be between 1 and 2048');
    }
    if (!_validId(id)) return Future.value(const Success(null));
    return _read(() async {
      final asset = await pm.AssetEntity.fromId(id.nativeId);
      if (asset == null ||
          mapAsset(asset, supportsFavorites: (await _sdk() ?? 0) >= 30) ==
              null ||
          !isCurrent()) {
        return null;
      }
      return asset.thumbnailDataWithSize(
        pm.ThumbnailSize(size, size),
        quality: 75,
      );
    });
  }

  @override
  Stream<void> observeChanges() {
    late StreamController<void> controller;
    var listening = false;
    void changed(Object _) {
      if (listening && isCurrent()) {
        _boundaries.clear();
        controller.add(null);
      }
    }

    controller = StreamController<void>(
      onListen: () async {
        listening = true;
        try {
          if (!await _hasAccess() || !listening || !isCurrent()) return;
          pm.PhotoManager.addChangeCallback(changed);
          await pm.PhotoManager.startChangeNotify();
        } catch (_) {
          if (listening) controller.addError(StateError('Gallery unavailable'));
        }
      },
      onCancel: () {
        listening = false;
        // Remove only our callback; other plugin consumers may still listen.
        pm.PhotoManager.removeChangeCallback(changed);
      },
    );
    return controller.stream;
  }
}

final class _InvalidGalleryCursor implements Exception {
  const _InvalidGalleryCursor();
}
