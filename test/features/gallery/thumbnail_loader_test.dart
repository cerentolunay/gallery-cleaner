import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_thumbnail_provider.dart';
import 'package:gallery_cleaner/features/gallery/data/thumbnail_loader.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';

import 'support/controlled_gallery_repository.dart';

ThumbnailRequest request(int n, {int size = 192}) => (
  id: MediaId(platform: MediaPlatform.android, nativeId: 'fixture-$n'),
  size: size,
);

void main() {
  late ControlledGalleryRepository repository;
  late ThumbnailLoader loader;
  setUp(() {
    repository = ControlledGalleryRepository();
    loader = ThumbnailLoader(
      repository: repository,
      maxBytes: 12,
      maxEntries: 2,
    );
  });
  tearDown(() async {
    loader.dispose();
    await repository.changes.close();
  });
  void bytes(int count) =>
      repository.thumbnails.add(Future.value(Success(Uint8List(count))));

  test(
    'shared in-flight requests deduplicate and cache hits do not read',
    () async {
      final reply = Completer<Result<Uint8List?>>();
      repository.thumbnails.add(reply.future);
      final first = loader.load(request(1));
      final second = loader.load(request(1));
      expect(identical(first, second), isTrue);
      expect(repository.thumbnailCalls, 1);
      reply.complete(Success(Uint8List(8)));
      await first;
      await loader.load(request(1));
      expect(repository.thumbnailCalls, 1);
      expect(loader.cachedBytes, 8);
    },
  );

  test(
    'explicit retry evicts one cached request and preserves the other preview',
    () async {
      bytes(4);
      await loader.load(request(1));
      bytes(3);
      await loader.load(request(2));
      loader.evictCached(request(1));
      expect(loader.cachedBytes, 3);
      expect(loader.cachedEntries, 1);
      await loader.load(request(2));
      expect(repository.thumbnailCalls, 2);
      bytes(5);
      await loader.load(request(1));
      expect(repository.thumbnailCalls, 3);
      expect(loader.cachedBytes, 8);
    },
  );
  test('LRU enforces both byte and entry budgets', () async {
    bytes(6);
    await loader.load(request(1));
    bytes(6);
    await loader.load(request(2));
    await loader.load(request(1));
    bytes(6);
    await loader.load(request(3));
    expect(loader.cachedBytes, 12);
    expect(loader.cachedEntries, 2);
    bytes(6);
    await loader.load(request(2));
    expect(repository.thumbnailCalls, 4);
  });

  test(
    'concurrency and queue are bounded, disposed jobs never start',
    () async {
      loader.dispose();
      loader = ThumbnailLoader(
        repository: repository,
        maxConcurrent: 2,
        maxPending: 3,
      );
      final a = Completer<Result<Uint8List?>>(),
          b = Completer<Result<Uint8List?>>();
      repository.thumbnails.addAll([a.future, b.future]);
      final f1 = loader.load(request(1)),
          f2 = loader.load(request(2)),
          f3 = loader.load(request(3));
      expect(await loader.load(request(4)), isA<Failed>());
      expect(repository.thumbnailCalls, 2);
      expect(loader.pendingCount, 3);
      loader.dispose();
      expect(await f1, isA<Failed>());
      expect(await f2, isA<Failed>());
      expect(await f3, isA<Failed>());
      a.complete(Success(Uint8List(3)));
      b.complete(Success(Uint8List(3)));
      await Future<void>.delayed(Duration.zero);
      expect(loader.cachedBytes, 0);
      expect(repository.thumbnailCalls, 2);
    },
  );

  test(
    'failure and oversized results are not cached; retry is explicit',
    () async {
      repository.thumbnails.add(
        Future.value(const Failed(Failure.galleryUnavailable)),
      );
      expect(await loader.load(request(1)), isA<Failed>());
      expect(loader.cachedEntries, 0);
      bytes(13);
      expect(await loader.load(request(1)), isA<Failed>());
      bytes(4);
      expect(await loader.load(request(1)), isA<Success>());
      expect(loader.cachedBytes, 4);
    },
  );

  test('different sizes use different keys; dimensions are capped', () async {
    bytes(4);
    await loader.load(request(1));
    bytes(4);
    await loader.load(request(1, size: 384));
    expect(loader.cachedEntries, 2);
    expect(() => loader.load(request(1, size: 2048)), throwsArgumentError);
    expect(repository.thumbnailCalls, 2);
    expect(galleryThumbnailSize(320, 3), 1024);
    expect(galleryThumbnailSize(100, 1), 192);
    expect(galleryThumbnailSize(2000, 4), 1024);
  });

  test('a small view cannot retain an oversized backing buffer', () async {
    final backing = Uint8List(1024 * 1024);
    repository.thumbnails.add(
      Future.value(Success(Uint8List.sublistView(backing, 0, 4))),
    );
    final result = await loader.load(request(1)) as Success<Uint8List?>;
    expect(result.value!.buffer.lengthInBytes, 4);
    expect(loader.cachedBytes, 4);
  });

  test(
    'queued work starts after a slot completes, without exceeding concurrency',
    () async {
      final first = Completer<Result<Uint8List?>>();
      final second = Completer<Result<Uint8List?>>();
      repository.thumbnails.addAll([first.future, second.future]);
      bytes(2);
      final a = loader.load(request(1)),
          b = loader.load(request(2)),
          c = loader.load(request(3));
      expect(repository.thumbnailCalls, 2);
      first.complete(Success(Uint8List(2)));
      await a;
      expect(repository.thumbnailCalls, 3);
      expect(loader.activeCount, lessThanOrEqualTo(2));
      second.complete(Success(Uint8List(2)));
      await b;
      await c;
    },
  );

  test(
    'eviction reports only owned bytes and disposal clears the cache',
    () async {
      final evicted = <bool>[];
      loader.dispose();
      loader = ThumbnailLoader(
        repository: repository,
        maxEntries: 1,
        onEvict: (_, disposed) => evicted.add(disposed),
      );
      bytes(4);
      await loader.load(request(1));
      bytes(4);
      await loader.load(request(2));
      expect(evicted, [false]);
      loader.dispose();
      expect(evicted, [false, true]);
      expect(loader.cachedEntries, 0);
    },
  );
}
