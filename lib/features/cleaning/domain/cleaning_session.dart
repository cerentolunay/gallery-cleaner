import '../../gallery/domain/gallery_filter.dart';

enum CleaningSessionStatus {
  active,
  paused,
  review,
  executing,
  completed,
  partial,
  recoveryRequired,
}

final class CleaningSession {
  CleaningSession({
    required this.id,
    required this.filter,
    required this.status,
    required this.revision,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.cursor,
  }) : createdAt = createdAt.toUtc(),
       updatedAt = updatedAt.toUtc();

  final String id;
  final GalleryFilter filter;
  final CleaningSessionStatus status;
  final int revision;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Ordinal of the current item in this session.
  final int? cursor;
}
