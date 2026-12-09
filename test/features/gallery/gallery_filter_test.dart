import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/data/fake_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';

void main() {
  test(
    'local calendar days include the last day and exclude next midnight',
    () {
      final filter = GalleryFilter.forLocalDays(
        firstDay: DateTime(2026, 12, 9, 17),
        lastDay: DateTime(2026, 12, 9, 18),
      );
      expect(filter.startInclusive, DateTime(2026, 12, 9).toUtc());
      expect(filter.endExclusive, DateTime(2026, 12, 10).toUtc());
      expect(filter.matchesCaptureTime(filter.startInclusive), isTrue);
      expect(
        filter.matchesCaptureTime(
          filter.endExclusive!.subtract(const Duration(microseconds: 1)),
        ),
        isTrue,
      );
      expect(filter.matchesCaptureTime(filter.endExclusive), isFalse);
      expect(
        filter.matchesCaptureTime(
          filter.startInclusive!.subtract(const Duration(microseconds: 1)),
        ),
        isFalse,
      );
    },
  );
  test('month rollover and leap day use calendar boundaries', () {
    final december = GalleryFilter.forLocalMonth(year: 2026, month: 12);
    expect(december.endExclusive, DateTime(2027).toUtc());
    final leap = GalleryFilter.forLocalMonth(year: 2024, month: 2);
    expect(leap.startInclusive, DateTime(2024, 2).toUtc());
    expect(leap.endExclusive, DateTime(2024, 3).toUtc());
    expect(
      leap.matchesCaptureTime(DateTime(2024, 2, 29, 23, 59).toUtc()),
      isTrue,
    );
  });
  test('UTC+3 local midnight includes previous UTC date', () {
    final filter = GalleryFilter.forLocalDays(
      firstDay: DateTime.utc(2026, 1, 1),
      lastDay: DateTime.utc(2026, 1, 1),
      midnight: (y, m, d) =>
          DateTime.utc(y, m, d).subtract(const Duration(hours: 3)),
    );
    expect(filter.startInclusive, DateTime.utc(2025, 12, 31, 21));
    expect(filter.endExclusive, DateTime.utc(2026, 1, 1, 21));
  });
  test('spring daylight-saving boundary spans 23 hours', () {
    final filter = GalleryFilter.forLocalDays(
      firstDay: DateTime.utc(2026, 3, 8),
      lastDay: DateTime.utc(2026, 3, 8),
      midnight: (y, m, d) => DateTime.utc(y, m, d, d == 8 ? 5 : 4),
    );
    expect(filter.endExclusive!.difference(filter.startInclusive!).inHours, 23);
    expect(filter.matchesCaptureTime(DateTime.utc(2026, 3, 9, 4)), isFalse);
  });
  test('autumn daylight-saving boundary spans 25 hours', () {
    final filter = GalleryFilter.forLocalDays(
      firstDay: DateTime.utc(2026, 11, 1),
      lastDay: DateTime.utc(2026, 11, 1),
      midnight: (y, m, d) => DateTime.utc(y, m, d, d == 1 ? 4 : 5),
    );
    expect(filter.endExclusive!.difference(filter.startInclusive!).inHours, 25);
  });
  test('reverse calendar dates and invalid months are rejected', () {
    expect(
      () => GalleryFilter.forLocalDays(
        firstDay: DateTime(2026, 2, 2),
        lastDay: DateTime(2026, 2, 1),
      ),
      throwsArgumentError,
    );
    for (final month in [0, 13]) {
      expect(
        () => GalleryFilter.forLocalMonth(year: 2026, month: month),
        throwsArgumentError,
      );
    }
  });
  test('unknown dates are visible only without any date bound', () {
    expect(GalleryFilter().matchesCaptureTime(null), isTrue);
    expect(
      GalleryFilter(
        startInclusive: DateTime.utc(2026),
      ).matchesCaptureTime(null),
      isFalse,
    );
    expect(
      GalleryFilter(endExclusive: DateTime.utc(2027)).matchesCaptureTime(null),
      isFalse,
    );
  });
  test(
    'equivalent UTC filters have value equality and separate album scopes',
    () {
      final a = GalleryFilter(
        albumId: 'camera',
        startInclusive: DateTime.parse('2026-01-01T03:00:00+03:00'),
      );
      final b = GalleryFilter(
        albumId: 'camera',
        startInclusive: DateTime.utc(2026),
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(GalleryFilter(startInclusive: DateTime.utc(2026))));
    },
  );
  test(
    'same day fake result excludes out-of-range dates and unknowns',
    () async {
      final filter = GalleryFilter(
        startInclusive: DateTime.utc(2026, 1, 7),
        endExclusive: DateTime.utc(2026, 1, 8),
      );
      final result =
          await FakeGalleryRepository().pageAssets(filter: filter, limit: 50)
              as Success<AssetPage>;
      expect(result.value.items.length, 2);
      expect(
        result.value.items.every(
          (item) => item.capturedAt == DateTime.utc(2026, 1, 7),
        ),
        isTrue,
      );
      expect(
        result.value.items[0].id.compareTo(result.value.items[1].id),
        lessThan(0),
      );
    },
  );
  test('missing and empty album never falls back to all photos', () async {
    final repository = FakeGalleryRepository();
    final empty =
        await repository.pageAssets(
              filter: GalleryFilter(albumId: 'missing'),
              limit: 50,
            )
            as Success<AssetPage>;
    final all =
        await repository.pageAssets(filter: GalleryFilter(), limit: 50)
            as Success<AssetPage>;
    expect(empty.value.items, isEmpty);
    expect(all.value.items.length, 10);
    expect(all.value.items.last.capturedAt, isNull);
  });
}
