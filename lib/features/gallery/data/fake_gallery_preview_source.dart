import '../../../core/result.dart';
import '../domain/gallery_preview_source.dart';

final class FakeGalleryPreviewSource implements GalleryPreviewSource {
  const FakeGalleryPreviewSource(this.result);

  final Result<int> result;

  @override
  Result<int> countPhotos() => result;
}
