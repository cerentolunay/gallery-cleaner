import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';

const _id = MediaId(
  platform: MediaPlatform.android,
  nativeId: 'fixture-01',
  volume: 'external_primary',
);

void main() {
  test('media identity includes platform, native ID and volume', () {
    final same = MediaId(
      platform: MediaPlatform.android,
      nativeId: 'fixture-01',
      volume: 'external_primary',
    );
    const otherPlatform = MediaId(
      platform: MediaPlatform.ios,
      nativeId: 'fixture-01',
      volume: 'external_primary',
    );
    const otherVolume = MediaId(
      platform: MediaPlatform.android,
      nativeId: 'fixture-01',
      volume: 'external_secondary',
    );
    const otherNativeId = MediaId(
      platform: MediaPlatform.android,
      nativeId: 'fixture-02',
      volume: 'external_primary',
    );

    expect(same, _id);
    expect(same.hashCode, _id.hashCode);
    expect(same.compareTo(_id), 0);
    expect({
      _id,
      same,
      otherPlatform,
      otherVolume,
      otherNativeId,
    }, hasLength(4));
  });

  test('media reference retains unknown metadata and normalizes dates', () {
    final unknown = MediaRef(id: _id);
    final known = MediaRef(
      id: _id,
      capturedAt: DateTime.parse('2026-01-03T03:00:00+03:00'),
      bytes: 0,
      isFavorite: false,
    );

    expect(unknown.capturedAt, isNull);
    expect(unknown.bytes, isNull);
    expect(unknown.isFavorite, isNull);
    expect(known.capturedAt, DateTime.utc(2026, 1, 3));
    expect(known.capturedAt!.isUtc, isTrue);
    expect(known.bytes, 0);
    expect(known.isFavorite, isFalse);
  });

  test('date bounds are inclusive at the start and exclusive at the end', () {
    final start = DateTime.utc(2026, 1, 3);
    final end = DateTime.utc(2026, 1, 4);
    final filter = GalleryFilter(startInclusive: start, endExclusive: end);

    expect(filter.matchesCaptureTime(start), isTrue);
    expect(filter.matchesCaptureTime(end), isFalse);
    expect(filter.matchesCaptureTime(null), isFalse);
    expect(GalleryFilter().matchesCaptureTime(null), isTrue);
    expect(GalleryFilter(endExclusive: end).matchesCaptureTime(start), isTrue);
    expect(
      GalleryFilter(startInclusive: start).matchesCaptureTime(end),
      isTrue,
    );
    expect(
      () => GalleryFilter(startInclusive: end, endExclusive: start),
      throwsArgumentError,
    );
  });

  test('an asset page owns a read-only copy of its items', () {
    final media = MediaRef(id: _id);
    final input = [media];
    final page = AssetPage(items: input, nextCursor: _id);

    input.clear();

    expect(page.items, [media]);
    expect(() => page.items.clear(), throwsUnsupportedError);
    expect(page.nextCursor, _id);
  });
}
