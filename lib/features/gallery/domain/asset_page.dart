import 'media_id.dart';
import 'media_ref.dart';

final class AssetPage {
  AssetPage({required Iterable<MediaRef> items, this.nextCursor})
    : items = List.unmodifiable(items);

  final List<MediaRef> items;

  /// Pass this cursor back with the same filter to continue pagination.
  final MediaId? nextCursor;
}
