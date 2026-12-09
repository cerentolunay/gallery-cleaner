/// A calendar midnight resolver. Defaults to the device's local time zone.
/// Tests may supply explicit UTC instants for daylight-saving boundaries.
typedef CalendarMidnight = DateTime Function(int year, int month, int day);

final class GalleryFilter {
  GalleryFilter({
    this.albumId,
    DateTime? startInclusive,
    DateTime? endExclusive,
  }) : startInclusive = startInclusive?.toUtc(),
       endExclusive = endExclusive?.toUtc() {
    if (this.startInclusive != null &&
        this.endExclusive != null &&
        this.endExclusive!.isBefore(this.startInclusive!)) {
      throw ArgumentError('End precedes start');
    }
  }

  /// Inputs are calendar dates: their year/month/day fields, not instants.
  /// Build the next calendar midnight before converting to UTC; adding 24h
  /// to an instant would be wrong on 23/25-hour daylight-saving days.
  factory GalleryFilter.forLocalDays({
    String? albumId,
    required DateTime firstDay,
    required DateTime lastDay,
    CalendarMidnight? midnight,
  }) {
    if (DateTime.utc(
      lastDay.year,
      lastDay.month,
      lastDay.day,
    ).isBefore(DateTime.utc(firstDay.year, firstDay.month, firstDay.day))) {
      throw ArgumentError('Last calendar day precedes first');
    }
    final boundary = midnight ?? DateTime.new;
    final next = DateTime.utc(lastDay.year, lastDay.month, lastDay.day + 1);
    return GalleryFilter(
      albumId: albumId,
      startInclusive: boundary(firstDay.year, firstDay.month, firstDay.day),
      endExclusive: boundary(next.year, next.month, next.day),
    );
  }

  factory GalleryFilter.forLocalMonth({
    String? albumId,
    required int year,
    required int month,
    CalendarMidnight? midnight,
  }) {
    if (month < 1 || month > 12) throw ArgumentError('Invalid month');
    return GalleryFilter.forLocalDays(
      albumId: albumId,
      firstDay: DateTime.utc(year, month),
      lastDay: DateTime.utc(year, month + 1, 0),
      midnight: midnight,
    );
  }

  /// null is an explicit all-accessible-photos choice, never a missing album.
  final String? albumId;
  final DateTime? startInclusive;
  final DateTime? endExclusive;

  bool matchesCaptureTime(DateTime? capturedAt) {
    final start = startInclusive;
    final end = endExclusive;
    if (capturedAt == null) return start == null && end == null;
    return (start == null || !capturedAt.isBefore(start)) &&
        (end == null || capturedAt.isBefore(end));
  }

  @override
  bool operator ==(Object other) =>
      other is GalleryFilter &&
      albumId == other.albumId &&
      startInclusive == other.startInclusive &&
      endExclusive == other.endExclusive;

  @override
  int get hashCode => Object.hash(albumId, startInclusive, endExclusive);
}
