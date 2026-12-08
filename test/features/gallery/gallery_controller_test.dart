import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_controller.dart';
import 'package:gallery_cleaner/features/gallery/data/device_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/data/fake_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';

import 'support/controlled_gallery_repository.dart';
import 'support/fake_gallery_permission_gateway.dart';

void main() {
  late FakeGalleryPermissionGateway permissions;
  late ControlledGalleryRepository repository;
  late ProviderContainer container;
  late GalleryFilter filter;
  setUp(() {
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    repository = ControlledGalleryRepository();
    filter = GalleryFilter();
    container = ProviderContainer(
      overrides: [
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        galleryRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await repository.changes.close();
  });
  Future<void> grant() =>
      container.read(galleryPermissionProvider.notifier).refresh();
  void listen() =>
      container.listen(galleryControllerProvider(filter), (_, _) {});

  test('closed permission does not read repository', () async {
    listen();
    final page = await container.read(galleryControllerProvider(filter).future);
    expect(page.items, isEmpty);
    expect(repository.pageCalls, 0);
  });

  test('loading then data; empty success differs from failure', () async {
    await grant();
    final response = Completer<Result<AssetPage>>();
    repository.pages.add(response.future);
    listen();
    expect(container.read(galleryControllerProvider(filter)).isLoading, isTrue);
    response.complete(Success(AssetPage(items: const [])));
    expect(
      (await container.read(galleryControllerProvider(filter).future)).items,
      isEmpty,
    );
    repository.pages.add(
      Future.value(const Failed(Failure.galleryUnavailable)),
    );
    container.invalidate(galleryControllerProvider(filter));
    await expectLater(
      container.read(galleryControllerProvider(filter).future),
      throwsStateError,
    );
    expect(container.read(galleryControllerProvider(filter)).hasError, isTrue);
  });

  test(
    'revocation drops an in-flight page and old reply cannot restore it',
    () async {
      await grant();
      final response = Completer<Result<AssetPage>>();
      repository.pages.add(response.future);
      listen();
      container.read(galleryControllerProvider(filter));
      permissions.access = accessFor(PermissionState.denied);
      await grant();
      final blocked = await container.read(
        galleryControllerProvider(filter).future,
      );
      expect(blocked.items, isEmpty);
      response.complete(
        await repository.fake.pageAssets(filter: filter, limit: 5),
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(galleryControllerProvider(filter)).requireValue.items,
        isEmpty,
      );
    },
  );

  test('background clears data, resume reloads a fresh revision', () async {
    await grant();
    listen();
    expect(
      (await container.read(galleryControllerProvider(filter).future)).items,
      hasLength(10),
    );
    container.read(galleryPermissionProvider.notifier).suspend();
    expect(
      (await container.read(galleryControllerProvider(filter).future)).items,
      isEmpty,
    );
    await container.read(galleryPermissionProvider.notifier).resume();
    expect(
      (await container.read(galleryControllerProvider(filter).future)).items,
      hasLength(10),
    );
    expect(repository.pageCalls, 2);
  });

  test(
    'gallery change reloads but notification error cannot create a retry loop',
    () async {
      await grant();
      listen();
      await container.read(galleryControllerProvider(filter).future);
      repository.changes.add(null);
      await Future<void>.delayed(Duration.zero);
      await container.read(galleryControllerProvider(filter).future);
      expect(repository.pageCalls, 2);
      repository.changes.addError(StateError('synthetic'));
      await Future<void>.delayed(Duration.zero);
      expect(repository.pageCalls, 2);
    },
  );

  test('late thumbnail disappears after permission is revoked', () async {
    await grant();
    const id = MediaId(
      platform: MediaPlatform.android,
      nativeId: 'fixture-01',
      volume: 'external_primary',
    );
    final pending = Completer<Result<Uint8List?>>();
    repository.thumbnails.add(pending.future);
    final provider = galleryThumbnailProvider(id);
    container.listen(provider, (_, _) {});
    container.read(provider);
    permissions.access = accessFor(PermissionState.denied);
    await grant();
    expect(await container.read(provider.future), isNull);
    pending.complete(Success(Uint8List.fromList([1, 2, 3])));
    await Future<void>.delayed(Duration.zero);
    expect(container.read(provider).requireValue, isNull);
  });

  test(
    'a fresh limited revision re-reads even when permission enum is unchanged',
    () async {
      permissions.access = accessFor(PermissionState.limited);
      await grant();
      listen();
      await container.read(galleryControllerProvider(filter).future);
      await grant();
      await container.read(galleryControllerProvider(filter).future);
      expect(repository.pageCalls, 2);
    },
  );

  test(
    'composition chooses real adapter by default and fake only on explicit override',
    () {
      final real = ProviderContainer(
        overrides: [
          galleryPermissionGatewayProvider.overrideWithValue(permissions),
        ],
      );
      final fake = ProviderContainer(
        overrides: [useFakeGalleryProvider.overrideWithValue(true)],
      );
      addTearDown(real.dispose);
      addTearDown(fake.dispose);
      expect(
        real.read(galleryRepositoryProvider),
        isA<DeviceGalleryRepository>(),
      );
      expect(
        fake.read(galleryRepositoryProvider),
        isA<FakeGalleryRepository>(),
      );
    },
  );
  test(
    'unsupported platform cannot enumerate even when a gateway reports access',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final real = ProviderContainer(
        overrides: [
          galleryPermissionGatewayProvider.overrideWithValue(permissions),
        ],
      );
      try {
        await real.read(galleryPermissionProvider.notifier).refresh();
        final before = permissions.checkCalls;
        final result = await real
            .read(galleryRepositoryProvider)
            .pageAssets(filter: filter, limit: 5);
        expect(result, isA<Failed<AssetPage>>());
        expect(permissions.checkCalls, before);
      } finally {
        real.dispose();
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  test(
    'retained repository instance is unusable after its permission revision expires',
    () async {
      final real = ProviderContainer(
        overrides: [
          galleryPermissionGatewayProvider.overrideWithValue(permissions),
        ],
      );
      addTearDown(real.dispose);
      await real.read(galleryPermissionProvider.notifier).refresh();
      real.listen(galleryRepositoryProvider, (_, _) {});
      final old = real.read(galleryRepositoryProvider);
      await real.read(galleryPermissionProvider.notifier).refresh();
      final result = await old.pageAssets(filter: filter, limit: 5);
      expect(result, isA<Failed<AssetPage>>());
    },
  );
}
