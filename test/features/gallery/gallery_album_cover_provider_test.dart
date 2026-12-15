import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_album_cover_provider.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';

import 'support/controlled_gallery_repository.dart';
import 'support/fake_gallery_permission_gateway.dart';

void main() {
  test(
    'a cover reads one metadata item and never requests photo permission',
    () async {
      final gallery = ControlledGalleryRepository();
      final permissions = FakeGalleryPermissionGateway()
        ..access = accessFor(PermissionState.authorized);
      final container = ProviderContainer(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(gallery),
          galleryPermissionGatewayProvider.overrideWithValue(permissions),
        ],
      );
      addTearDown(container.dispose);
      addTearDown(gallery.changes.close);
      await container.read(galleryPermissionProvider.notifier).refresh();
      final subscription = container.listen(
        galleryAlbumCoverProvider('camera'),
        (_, _) {},
      );
      addTearDown(subscription.close);
      final cover = await container.read(
        galleryAlbumCoverProvider('camera').future,
      );
      expect(cover, isNotNull);
      expect(gallery.pageCalls, 1);
      expect(gallery.thumbnailCalls, 0);
      expect(permissions.requestCalls, 0);
    },
  );

  test(
    'permission loss drops a pending cover and cannot publish its old item',
    () async {
      final gallery = ControlledGalleryRepository();
      final pending = Completer<Result<AssetPage>>();
      gallery.pages.add(pending.future);
      final permissions = FakeGalleryPermissionGateway()
        ..access = accessFor(PermissionState.authorized);
      final container = ProviderContainer(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(gallery),
          galleryPermissionGatewayProvider.overrideWithValue(permissions),
        ],
      );
      addTearDown(container.dispose);
      addTearDown(gallery.changes.close);
      await container.read(galleryPermissionProvider.notifier).refresh();
      final subscription = container.listen(
        galleryAlbumCoverProvider('camera'),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await Future<void>.delayed(Duration.zero);
      permissions.access = accessFor(PermissionState.denied);
      await container.read(galleryPermissionProvider.notifier).refresh();
      final previous = await gallery.fake.pageAssets(
        filter: GalleryFilter(albumId: 'camera'),
        limit: 1,
      );
      pending.complete(previous);
      expect(
        await container.read(galleryAlbumCoverProvider('camera').future),
        isNull,
      );
      expect(gallery.pageCalls, 1);
      expect(permissions.requestCalls, 0);
    },
  );
}
