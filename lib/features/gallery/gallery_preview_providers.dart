import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/result.dart';
import 'data/fake_gallery_preview_source.dart';
import 'domain/gallery_preview_source.dart';

final galleryPreviewSourceProvider = Provider<GalleryPreviewSource>(
  (ref) => const FakeGalleryPreviewSource(Success(3)),
);

final galleryPreviewProvider = Provider<Result<int>>(
  (ref) => ref.watch(galleryPreviewSourceProvider).countPhotos(),
);
