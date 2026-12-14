import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';

/// Four geometric PNG templates are prepared before any measured frame window.
/// Each thumbnail gets its own buffer, as MemoryImage keys use byte identity.
final class Eng28SyntheticGallery implements GalleryRepository {
  Eng28SyntheticGallery(this.templates, {this.count = 300});

  final Map<int, Uint8List> templates;
  final int count;
  int forbiddenPermissionRequests = 0;
  int thumbnailReads = 0;
  int pageReads = 0;
  int maxPageSize = 0;

  static Future<Map<int, Uint8List>> createTemplates() async {
    final templates = <int, Uint8List>{};
    for (final size in [192, 384, 768, 1024]) {
      final width = size * 3 ~/ 4;
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 12; x++) {
          canvas.drawRect(
            ui.Rect.fromLTWH(
              x * width / 12,
              y * size / 16,
              width / 12 + 1,
              size / 16 + 1,
            ),
            ui.Paint()
              ..color = ui.Color.fromARGB(
                255,
                (x * 31 + y * 13) % 256,
                (x * 11 + y * 41) % 256,
                (x * 47 + y * 7) % 256,
              ),
          );
        }
      }
      final picture = recorder.endRecording();
      final image = await picture.toImage(width, size);
      try {
        final encoded = (await image.toByteData(
          format: ui.ImageByteFormat.png,
        ))!;
        templates[size] = Uint8List.fromList(encoded.buffer.asUint8List());
      } finally {
        image.dispose();
        picture.dispose();
      }
    }
    return templates;
  }

  MediaRef _photo(int index) => MediaRef(
    id: MediaId(
      platform: MediaPlatform.android,
      nativeId: 'eng28-generated-${index.toString().padLeft(6, '0')}',
      volume: 'eng28-synthetic',
    ),
    capturedAt: DateTime.utc(
      2026,
      12,
      14,
      12,
    ).subtract(Duration(seconds: index)),
    width: 768,
    height: 1024,
    bytes: null,
    isFavorite: false,
  );

  int? _index(MediaId id) {
    if (id.platform != MediaPlatform.android ||
        id.volume != 'eng28-synthetic' ||
        !id.nativeId.startsWith('eng28-generated-')) {
      return null;
    }
    final index = int.tryParse(
      id.nativeId.substring('eng28-generated-'.length),
    );
    return index != null && index >= 0 && index < count ? index : null;
  }

  @override
  Future<Result<PermissionState>> permission() async =>
      const Success(PermissionState.authorized);

  @override
  Future<Result<PermissionState>> requestPermission() async {
    forbiddenPermissionRequests++;
    throw StateError('Synthetic performance never requests gallery permission');
  }

  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() async => const Success([
    GalleryAlbum(id: 'eng28-generated', name: 'Generated performance fixtures'),
  ]);

  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) async {
    pageReads++;
    if (limit > maxPageSize) maxPageSize = limit;
    final previous = cursor == null ? -1 : _index(cursor);
    if (limit < 1 || limit > 50 || previous == null) {
      return const Failed(Failure.invalidCursor);
    }
    if (filter.albumId != null && filter.albumId != 'eng28-generated') {
      throw StateError('Non-synthetic performance album refused');
    }
    final start = previous + 1;
    final end = (start + limit).clamp(0, count);
    final photos = [
      for (var index = start; index < end; index++)
        if (filter.matchesCaptureTime(_photo(index).capturedAt)) _photo(index),
    ];
    return Success(
      AssetPage(
        items: photos,
        nextCursor: end < count ? _photo(end - 1).id : null,
      ),
    );
  }

  @override
  Future<Result<MediaRef?>> resolve(MediaId id) async {
    final index = _index(id);
    return Success(index == null ? null : _photo(index));
  }

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) async {
    if (_index(id) == null || !templates.containsKey(size)) {
      throw StateError('Non-synthetic performance thumbnail refused');
    }
    thumbnailReads++;
    return Success(Uint8List.fromList(templates[size]!));
  }

  @override
  Stream<void> observeChanges() => const Stream.empty();
}

final class Eng28SyntheticPermission implements GalleryPermissionGateway {
  int mutationCalls = 0;

  @override
  Future<Result<GalleryPermissionAccess>> check() async => const Success(
    GalleryPermissionAccess(permission: PermissionState.authorized),
  );

  Never _refuse() {
    mutationCalls++;
    throw StateError('Synthetic performance never opens a permission action');
  }

  @override
  Future<Result<GalleryPermissionAccess>> request() async => _refuse();
  @override
  Future<Result<void>> openSettings() async => _refuse();
  @override
  Future<Result<void>> manageSelectedPhotos() async => _refuse();
}
