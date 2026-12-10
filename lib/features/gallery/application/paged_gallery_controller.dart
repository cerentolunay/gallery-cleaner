import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../domain/asset_page.dart';
import '../domain/gallery_filter.dart';
import '../domain/gallery_repository.dart';
import '../domain/media_id.dart';
import '../domain/media_ref.dart';
import '../gallery_permission_providers.dart';
import '../gallery_repository_providers.dart';
import 'gallery_read_scope.dart';

final pagedGalleryProvider = AsyncNotifierProvider.autoDispose
    .family<PagedGalleryController, PagedGalleryState, GalleryFilter>(
      PagedGalleryController.new,
      retry: (_, _) => null,
    );

/// This is a bounded read window, not a persisted cleaning session snapshot.
final class PagedGalleryState {
  PagedGalleryState({
    required Iterable<MediaRef> items,
    this.nextCursor,
    this.skipped = 0,
    this.loadingMore = false,
    this.failure,
  }) : items = List.unmodifiable(items);

  final List<MediaRef> items;
  final MediaId? nextCursor;
  final int skipped;
  final bool loadingMore;
  final Failure? failure;
  int get loaded => skipped + items.length;
}

class PagedGalleryController extends AsyncNotifier<PagedGalleryState> {
  PagedGalleryController(this.filter);
  final GalleryFilter filter;
  static const pageSize = 50;
  static const maxItems = pageSize * 3;
  Object? _epoch;
  bool _busy = false;

  @override
  Future<PagedGalleryState> build() async {
    final epoch = Object();
    _epoch = epoch;
    _busy = false;
    ref.onDispose(() {
      if (identical(_epoch, epoch)) _epoch = null;
    });
    ref.watch(galleryReadScopeProvider);
    if (!ref.watch(galleryPermissionProvider).canRead) {
      return PagedGalleryState(items: const []);
    }
    final repository = ref.watch(galleryRepositoryProvider);
    final page = await _read(repository);
    if (!_current(epoch)) return PagedGalleryState(items: const []);
    if (page is Failed<AssetPage>) throw StateError('Gallery unavailable');
    return _merge(null, (page as Success<AssetPage>).value);
  }

  bool _current(Object epoch) =>
      ref.mounted &&
      identical(_epoch, epoch) &&
      ref.read(galleryPermissionProvider).canRead;

  Future<Result<AssetPage>> _read(
    GalleryRepository repository, {
    MediaId? cursor,
  }) async {
    try {
      return await repository.pageAssets(
        filter: filter,
        cursor: cursor,
        limit: pageSize,
      );
    } catch (_) {
      return const Failed(Failure.galleryUnavailable);
    }
  }

  /// Explicit user/read action; duplicate calls cannot start another request.
  Future<void> loadMore() async {
    final epoch = _epoch;
    if (epoch == null || !_current(epoch) || _busy || state.isLoading) return;
    final previous = state.asData?.value;
    final cursor = previous?.nextCursor;
    if (previous == null || cursor == null) return;
    _busy = true;
    state = AsyncData(
      PagedGalleryState(
        items: previous.items,
        nextCursor: cursor,
        skipped: previous.skipped,
        loadingMore: true,
      ),
    );
    final result = await _read(
      ref.read(galleryRepositoryProvider),
      cursor: cursor,
    );
    if (!_current(epoch)) return;
    _busy = false;
    state = AsyncData(switch (result) {
      Success<AssetPage>(:final value) => _merge(previous, value),
      Failed<AssetPage>(:final failure) => PagedGalleryState(
        items: previous.items,
        nextCursor: failure == Failure.invalidCursor ? null : cursor,
        skipped: previous.skipped,
        failure: failure,
      ),
    });
  }

  PagedGalleryState _merge(PagedGalleryState? previous, AssetPage page) {
    final items = [...?previous?.items];
    final ids = items.map((item) => item.id).toSet();
    final boundary = items.lastOrNull;
    var invalid =
        page.items.length > pageSize ||
        (page.nextCursor != null && page.nextCursor == previous?.nextCursor);
    if (invalid) return _invalidPage(previous);
    for (final item in page.items) {
      if (!ids.add(item.id)) continue;
      // Monotonic ordering also rejects duplicates from evicted windows,
      // without retaining a growing set of every ID ever seen.
      if (boundary != null && _compare(boundary, item) >= 0) {
        invalid = true;
        break;
      }
      if (items.isNotEmpty && _compare(items.last, item) >= 0) {
        invalid = true;
        break;
      }
      items.add(item);
    }
    if (previous != null &&
        items.length == previous.items.length &&
        page.nextCursor != null) {
      invalid = true;
    }
    if (invalid) {
      return _invalidPage(previous);
    }
    final evicted = items.length > maxItems ? items.length - maxItems : 0;
    return PagedGalleryState(
      items: items.skip(evicted),
      nextCursor: page.nextCursor,
      skipped: (previous?.skipped ?? 0) + evicted,
    );
  }

  static PagedGalleryState _invalidPage(PagedGalleryState? previous) {
    if (previous == null) throw StateError('Gallery unavailable');
    return PagedGalleryState(
      items: previous.items,
      skipped: previous.skipped,
      failure: Failure.invalidCursor,
    );
  }

  static int _compare(MediaRef left, MediaRef right) {
    final a = left.capturedAt;
    final b = right.capturedAt;
    if (a == null && b != null) return 1;
    if (a != null && b == null) return -1;
    final date = a != null && b != null ? b.compareTo(a) : 0;
    return date != 0 ? date : left.id.compareTo(right.id);
  }
}
