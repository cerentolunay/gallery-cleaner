import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/result.dart';
import 'data/photo_manager_gallery_probe_source.dart';
import 'domain/gallery_probe_source.dart';

final galleryProbeSourceProvider = Provider<GalleryProbeSource>((ref) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return const _UnsupportedProbeSource();
  }
  return PhotoManagerGalleryProbeSource();
});

final galleryProbeProvider =
    AsyncNotifierProvider<GalleryProbeController, GalleryProbeSnapshot>(
      GalleryProbeController.new,
    );

class GalleryProbeController extends AsyncNotifier<GalleryProbeSnapshot> {
  int _revision = 0;

  @override
  Future<GalleryProbeSnapshot> build() async {
    ref.onDispose(() => _revision++);
    return _unwrap(await ref.watch(galleryProbeSourceProvider).load());
  }

  Future<void> reload({bool requestPermission = false}) async {
    if (state.isLoading) return;
    final revision = ++_revision;
    state = const AsyncLoading();
    final source = ref.read(galleryProbeSourceProvider);
    final result = await AsyncValue.guard(
      () async =>
          _unwrap(await source.load(requestPermission: requestPermission)),
    );
    if (ref.mounted && revision == _revision) state = result;
  }

  GalleryProbeSnapshot _unwrap(Result<GalleryProbeSnapshot> result) =>
      switch (result) {
        Success(:final value) => value,
        Failed() => throw Failure.galleryUnavailable,
      };
}

final class _UnsupportedProbeSource implements GalleryProbeSource {
  const _UnsupportedProbeSource();

  @override
  Future<Result<GalleryProbeSnapshot>> load({
    bool requestPermission = false,
  }) async => const Failed(Failure.galleryUnavailable);
}
