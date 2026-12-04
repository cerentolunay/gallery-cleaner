final class GalleryFilter {
  GalleryFilter({
    this.albumId,
    DateTime? startInclusive,
    DateTime? endExclusive,
  }) : startInclusive = startInclusive?.toUtc(),
       endExclusive = endExclusive?.toUtc() {
    if (startInclusive != null &&
        endExclusive != null &&
        endExclusive.isBefore(startInclusive)) {
      throw ArgumentError.value(endExclusive, 'endExclusive', 'Precedes start');
    }
  }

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
}
