import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/application/paged_gallery_controller.dart';
import 'package:gallery_cleaner/features/gallery/data/thumbnail_loader.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';

/// Lazily generated metadata and synthetic encoded buffers. No device gallery
/// reads, permission dialogs, trash requests or photo identifiers in reports.
final class _VirtualGallery implements GalleryRepository {
  @override
  Future<Result<PermissionState>> permission() async =>
      const Success(PermissionState.authorized);
  @override
  Future<Result<PermissionState>> requestPermission() =>
      throw StateError('No permission requests');
  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() async => const Success([]);
  @override
  Future<Result<MediaRef?>> resolve(MediaId id) async => const Success(null);
  @override
  Stream<void> observeChanges() => const Stream.empty();
  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) async {
    final start = cursor == null ? 0 : int.parse(cursor.nativeId) + 1;
    final end = (start + limit).clamp(0, 50000);
    MediaRef item(int i) => MediaRef(
      id: MediaId(platform: MediaPlatform.android, nativeId: '$i'),
      capturedAt: DateTime.utc(2026).subtract(Duration(seconds: i)),
    );
    return Success(
      AssetPage(
        items: [for (var i = start; i < end; i++) item(i)],
        nextCursor: end < 50000 ? item(end - 1).id : null,
      ),
    );
  }

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) async =>
      Success(Uint8List(64 * 1024));
}

final class _SyntheticAccess implements GalleryPermissionGateway {
  @override
  Future<Result<GalleryPermissionAccess>> check() async => const Success(
    GalleryPermissionAccess(permission: PermissionState.authorized),
  );
  @override
  Future<Result<GalleryPermissionAccess>> request() =>
      throw StateError('No permission request in this test');
  @override
  Future<Result<void>> openSettings() =>
      throw StateError('No device settings in this test');
  @override
  Future<Result<void>> manageSelectedPhotos() =>
      throw StateError('No media selection in this test');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'ENG-11 profile: bounded reads across 50,000 synthetic records',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: Text(
                'ENG-11 synthetic memory test. No device photos or deletion.',
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        var checkpoint = <String, Object?>{'loaded': 0};
        Completer<void>? acknowledgement;
        developer.registerExtension('ext.eng11.memoryCheckpoint', (
          method,
          params,
        ) async {
          if (params['ack'] == '${checkpoint['loaded']}' &&
              acknowledgement != null &&
              !acknowledgement.isCompleted) {
            acknowledgement.complete();
          }
          return developer.ServiceExtensionResponse.result(
            jsonEncode(checkpoint),
          );
        });
        final source = _VirtualGallery();
        final container = ProviderContainer(
          overrides: [
            galleryPermissionGatewayProvider.overrideWithValue(
              _SyntheticAccess(),
            ),
            galleryRepositoryProvider.overrideWithValue(source),
          ],
        );
        final loader = ThumbnailLoader(repository: source);
        try {
          await container.read(galleryPermissionProvider.notifier).refresh();
          final filter = GalleryFilter();
          final provider = pagedGalleryProvider(filter);
          final subscription = container.listen(provider, (_, _) {});
          await container.read(provider.future);
          final samples = <Map<String, Object?>>[];
          for (var end = 50; end <= 50000; end += 50) {
            final page = container.read(provider).requireValue;
            expect(page.loaded, end);
            expect(page.items.length, lessThanOrEqualTo(150));
            await Future.wait(
              page.items
                  .skip(page.items.length - 3)
                  .map((media) => loader.load((id: media.id, size: 192))),
            );
            expect(loader.cachedBytes, lessThanOrEqualTo(4 * 1024 * 1024));
            expect(loader.cachedEntries, lessThanOrEqualTo(48));
            if ([50, 5000, 25000, 50000].contains(end)) {
              await Future<void>.delayed(const Duration(milliseconds: 750));
              checkpoint = {
                'loaded': end,
                'cachedBytes': loader.cachedBytes,
                'cachedEntries': loader.cachedEntries,
                'windowItems': page.items.length,
              };
              samples.add(checkpoint);
              acknowledgement = Completer<void>();
              await acknowledgement.future.timeout(const Duration(seconds: 45));
            }
            await container.read(provider.notifier).loadMore();
          }
          subscription.close();
          binding.reportData = {
            'mode': 'profile',
            'synthetic': true,
            'records': 50000,
            'samples': samples,
            'realGalleryPerformance': 'NOT RUN by this synthetic test',
          };
        } finally {
          loader.dispose();
          container.dispose();
          checkpoint = {...checkpoint, 'done': true};
        }
      });
    },
    skip: !Platform.isAndroid,
  );
}
