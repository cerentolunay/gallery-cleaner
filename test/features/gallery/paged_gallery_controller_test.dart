import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/application/paged_gallery_controller.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';

import 'support/controlled_gallery_repository.dart';
import 'support/fake_gallery_permission_gateway.dart';

MediaRef photo(int index) => MediaRef(
  id: MediaId(
    platform: MediaPlatform.android,
    nativeId: index.toString().padLeft(6, '0'),
    volume: 'external',
  ),
  capturedAt: DateTime.utc(2026).subtract(Duration(seconds: index)),
);

class GeneratedRepository extends ControlledGalleryRepository {
  GeneratedRepository(this.count);
  int count;
  final requested = <MediaId?>[];
  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) async {
    pageCalls++;
    requested.add(cursor);
    if (pages.isNotEmpty) return pages.removeFirst();
    final start = cursor == null ? 0 : int.parse(cursor.nativeId) + 1;
    final end = (start + limit).clamp(0, count);
    return Success(
      AssetPage(
        items: [for (var i = start; i < end; i++) photo(i)],
        nextCursor: end < count ? photo(end - 1).id : null,
      ),
    );
  }
}

void main() {
  late GeneratedRepository repository;
  late FakeGalleryPermissionGateway permissions;
  late ProviderContainer container;
  late GalleryFilter filter;
  setUp(() {
    repository = GeneratedRepository(50000);
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    container = ProviderContainer(
      overrides: [
        galleryRepositoryProvider.overrideWithValue(repository),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
      ],
    );
    filter = GalleryFilter();
  });
  tearDown(() async {
    container.dispose();
    await repository.changes.close();
  });
  Future<PagedGalleryState> start() async {
    await container.read(galleryPermissionProvider.notifier).refresh();
    container.listen(pagedGalleryProvider(filter), (_, _) {});
    return container.read(pagedGalleryProvider(filter).future);
  }

  PagedGalleryState current() =>
      container.read(pagedGalleryProvider(filter)).requireValue;

  test(
    '50,000 generated records retain at most 150 metadata objects',
    () async {
      await start();
      for (var end = 50; end <= 50000; end += 50) {
        final state = current();
        expect(state.loaded, end);
        expect(state.items.length, lessThanOrEqualTo(150));
        expect(state.items.map((p) => p.id).toSet().length, state.items.length);
        expect(int.parse(state.items.last.id.nativeId), end - 1);
        expect(int.parse(state.items.first.id.nativeId), state.skipped);
        await container.read(pagedGalleryProvider(filter).notifier).loadMore();
      }
      expect(current().nextCursor, isNull);
      expect(repository.pageCalls, 1000);
      expect(repository.thumbnailCalls, 0);
    },
  );

  test(
    'two requests while pending perform exactly one next-page read',
    () async {
      await start();
      final reply = Completer<Result<AssetPage>>();
      repository.pages.add(reply.future);
      final controller = container.read(pagedGalleryProvider(filter).notifier);
      final first = controller.loadMore();
      await controller.loadMore();
      expect(repository.pageCalls, 2);
      expect(current().loadingMore, isTrue);
      expect(current().items, hasLength(50));
      reply.complete(
        Success(
          AssetPage(
            items: [for (var i = 50; i < 100; i++) photo(i)],
            nextCursor: photo(99).id,
          ),
        ),
      );
      await first;
      expect(current().loaded, 100);
    },
  );

  test(
    'failed append preserves window and cursor; manual retry advances',
    () async {
      await start();
      repository.pages.add(
        Future.value(const Failed(Failure.galleryUnavailable)),
      );
      final controller = container.read(pagedGalleryProvider(filter).notifier);
      await controller.loadMore();
      expect(current().loaded, 50);
      expect(current().failure, Failure.galleryUnavailable);
      expect(current().loadingMore, isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(repository.pageCalls, 2);
      await controller.loadMore();
      expect(current().loaded, 100);
      expect(repository.requested[1], repository.requested[2]);
    },
  );

  test('overlap is deduplicated by identity', () async {
    await start();
    repository.pages.add(
      Future.value(
        Success(
          AssetPage(
            items: [photo(49), for (var i = 50; i < 99; i++) photo(i)],
            nextCursor: photo(98).id,
          ),
        ),
      ),
    );
    await container.read(pagedGalleryProvider(filter).notifier).loadMore();
    expect(current().loaded, 99);
    expect(current().items.map((p) => p.id).toSet().length, 99);
  });

  test(
    'repeated cursor or backwards data requires refresh, not a loop',
    () async {
      await start();
      repository.pages.add(
        Future.value(
          Success(AssetPage(items: [photo(0)], nextCursor: photo(49).id)),
        ),
      );
      await container.read(pagedGalleryProvider(filter).notifier).loadMore();
      expect(current().failure, Failure.invalidCursor);
      expect(current().nextCursor, isNull);
      await container.read(pagedGalleryProvider(filter).notifier).loadMore();
      expect(repository.pageCalls, 2);
    },
  );

  test('initial error has no automatic retries', () async {
    repository.pages.add(
      Future.value(const Failed(Failure.galleryUnavailable)),
    );
    await expectLater(start(), throwsStateError);
    await Future<void>.delayed(const Duration(milliseconds: 25));
    expect(repository.pageCalls, 1);
    container.invalidate(pagedGalleryProvider(filter));
    expect(
      (await container.read(pagedGalleryProvider(filter).future)).loaded,
      50,
    );
  });

  test('oversized initial page is rejected without another request', () async {
    repository.pages.add(
      Future.value(
        Success(AssetPage(items: [for (var i = 0; i < 51; i++) photo(i)])),
      ),
    );
    await expectLater(start(), throwsStateError);
    await Future<void>.delayed(Duration.zero);
    expect(repository.pageCalls, 1);
  });

  test('a duplicate from an evicted window cannot be appended', () async {
    await start();
    final controller = container.read(pagedGalleryProvider(filter).notifier);
    for (var i = 0; i < 3; i++) {
      await controller.loadMore();
    }
    expect(current().loaded, 200);
    expect(current().skipped, 50);
    repository.pages.add(Future.value(Success(AssetPage(items: [photo(0)]))));
    await controller.loadMore();
    expect(current().failure, Failure.invalidCursor);
    expect(current().loaded, 200);
    expect(current().items.first.id, photo(50).id);
    expect(current().nextCursor, isNull);
  });

  test(
    'background drops pending page and no late result restores media',
    () async {
      await start();
      final reply = Completer<Result<AssetPage>>();
      repository.pages.add(reply.future);
      final pending = container
          .read(pagedGalleryProvider(filter).notifier)
          .loadMore();
      container.read(galleryPermissionProvider.notifier).suspend();
      expect(
        (await container.read(pagedGalleryProvider(filter).future)).items,
        isEmpty,
      );
      reply.complete(Success(AssetPage(items: [photo(50)])));
      await pending;
      expect(current().items, isEmpty);
    },
  );

  test('same limited enum with a new revision starts from null', () async {
    permissions.access = accessFor(PermissionState.limited);
    await start();
    await container.read(pagedGalleryProvider(filter).notifier).loadMore();
    await container.read(galleryPermissionProvider.notifier).refresh();
    expect(
      (await container.read(pagedGalleryProvider(filter).future)).loaded,
      50,
    );
    expect(repository.requested.last, isNull);
  });

  test(
    'library change resets window; notification errors do not retry',
    () async {
      await start();
      await container.read(pagedGalleryProvider(filter).notifier).loadMore();
      repository.changes.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(
        (await container.read(pagedGalleryProvider(filter).future)).loaded,
        50,
      );
      final calls = repository.pageCalls;
      repository.changes.addError(StateError('synthetic'));
      await Future<void>.delayed(Duration.zero);
      expect(repository.pageCalls, calls);
    },
  );

  test('closed permission makes zero repository reads', () async {
    container.listen(pagedGalleryProvider(filter), (_, _) {});
    expect(
      (await container.read(pagedGalleryProvider(filter).future)).items,
      isEmpty,
    );
    expect(repository.pageCalls, 0);
  });

  test('disposed family discards an outstanding reply', () async {
    await start();
    final reply = Completer<Result<AssetPage>>();
    repository.pages.add(reply.future);
    final pending = container
        .read(pagedGalleryProvider(filter).notifier)
        .loadMore();
    container.invalidate(pagedGalleryProvider(filter));
    reply.complete(Success(AssetPage(items: [photo(50)])));
    await pending;
    expect(
      (await container.read(pagedGalleryProvider(filter).future)).loaded,
      50,
    );
  });
}
