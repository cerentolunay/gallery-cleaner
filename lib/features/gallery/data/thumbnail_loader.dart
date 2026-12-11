import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import '../../../core/result.dart';
import '../domain/gallery_repository.dart';
import '../domain/media_id.dart';

typedef ThumbnailRequest = ({MediaId id, int size});

/// Encoded byte LRU plus a bounded, deduplicated IO queue. Never reads originals.
final class ThumbnailLoader {
  ThumbnailLoader({
    required this.repository,
    this.maxBytes = 4 * 1024 * 1024,
    this.maxEntries = 48,
    this.maxConcurrent = 2,
    this.maxPending = 12,
    this.onEvict,
  }) {
    if (maxBytes < 1 || maxEntries < 1 || maxConcurrent < 1 || maxPending < 1) {
      throw ArgumentError('Invalid thumbnail budget');
    }
  }
  final GalleryRepository repository;
  final int maxBytes, maxEntries, maxConcurrent, maxPending;
  final void Function(Uint8List bytes, bool disposed)? onEvict;
  final _cache = <ThumbnailRequest, Uint8List>{};
  final _pending = <ThumbnailRequest, Completer<Result<Uint8List?>>>{};
  final _queue = Queue<ThumbnailRequest>();
  bool _closed = false;
  int _active = 0;
  int _bytes = 0;
  int get cachedBytes => _bytes;
  int get cachedEntries => _cache.length;
  int get pendingCount => _pending.length;
  int get activeCount => _active;

  Future<Result<Uint8List?>> load(ThumbnailRequest request) {
    if (request.size < 1 || request.size > 1024) {
      throw ArgumentError('Invalid thumbnail dimensions');
    }
    if (_closed) return Future.value(const Failed(Failure.galleryUnavailable));
    final cached = _cache.remove(request);
    if (cached != null) {
      _cache[request] = cached;
      return Future.value(Success(cached));
    }
    final existing = _pending[request];
    if (existing != null) return existing.future;
    if (_pending.length >= maxPending) {
      return Future.value(const Failed(Failure.galleryUnavailable));
    }
    final completer = Completer<Result<Uint8List?>>();
    _pending[request] = completer;
    _queue.add(request);
    _pump();
    return completer.future;
  }

  void _pump() {
    while (!_closed && _active < maxConcurrent && _queue.isNotEmpty) {
      final request = _queue.removeFirst();
      _active++;
      unawaited(_read(request));
    }
  }

  Future<void> _read(ThumbnailRequest request) async {
    Result<Uint8List?> result;
    try {
      result = await repository.thumbnail(request.id, size: request.size);
    } catch (_) {
      result = const Failed(Failure.galleryUnavailable);
    }
    _active--;
    final completion = _pending.remove(request);
    if (!_closed && completion != null) {
      if (result case Success<Uint8List?>(
        :final value?,
      ) when value.isNotEmpty) {
        if (value.lengthInBytes > maxBytes) {
          result = const Failed<Uint8List?>(Failure.galleryUnavailable);
        } else {
          // A tiny typed-data view may retain a much larger backing buffer.
          final owned = value.buffer.lengthInBytes == value.lengthInBytes
              ? value
              : Uint8List.fromList(value);
          result = Success<Uint8List?>(owned);
          _cache[request] = owned;
          _bytes += owned.lengthInBytes;
          while (_bytes > maxBytes || _cache.length > maxEntries) {
            final evicted = _cache.remove(_cache.keys.first)!;
            _bytes -= evicted.lengthInBytes;
            onEvict?.call(evicted, false);
          }
        }
      }
      completion.complete(result);
    }
    _pump();
  }

  /// Explicit retry drops only this completed encoded preview. In-flight
  /// requests keep their existing single-flight contract.
  void evictCached(ThumbnailRequest request) {
    final bytes = _cache.remove(request);
    if (bytes == null) return;
    _bytes -= bytes.lengthInBytes;
    onEvict?.call(bytes, false);
  }

  void dispose() {
    if (_closed) return;
    _closed = true;
    for (final bytes in _cache.values) {
      onEvict?.call(bytes, true);
    }
    _cache.clear();
    _bytes = 0;
    _queue.clear();
    for (final pending in _pending.values) {
      pending.complete(const Failed(Failure.galleryUnavailable));
    }
    _pending.clear();
  }
}
