import '../../../core/result.dart';
import 'cleaning_session.dart';

/// Metadata summary only. It does not identify or read library photos.
final class SessionResult {
  const SessionResult({
    required this.sessionId,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.total,
    required this.kept,
    required this.candidates,
    required this.unreviewed,
    required this.success,
    required this.cancelled,
    required this.failed,
    required this.unknown,
    required this.notRequested,
    required this.knownBytes,
    required this.unknownSizes,
    required this.hasOperations,
    required this.journalUnrecognized,
  });

  final String sessionId;
  final CleaningSessionStatus status;
  final DateTime createdAt, updatedAt;
  final int total, kept, candidates, unreviewed;
  final int success, cancelled, failed, unknown, notRequested;

  /// Known metadata bytes for verified-success items only. Moving an item to
  /// system trash does not prove that this amount of storage was freed.
  final int knownBytes, unknownSizes;
  final bool hasOperations, journalUnrecognized;
  int get processed => kept + candidates;
}

final class SessionHistoryCursor {
  SessionHistoryCursor({required DateTime updatedAt, required this.sessionId})
    : updatedAt = updatedAt.toUtc();
  final DateTime updatedAt;
  final String sessionId;

  @override
  bool operator ==(Object other) =>
      other is SessionHistoryCursor &&
      other.updatedAt == updatedAt &&
      other.sessionId == sessionId;
  @override
  int get hashCode => Object.hash(updatedAt, sessionId);
}

final class SessionHistoryPage {
  SessionHistoryPage({required List<SessionResult> items, this.next})
    : items = List.unmodifiable(items);
  final List<SessionResult> items;
  final SessionHistoryCursor? next;
}

abstract interface class SessionResultsRepository {
  Future<Result<SessionResult?>> detail(String sessionId);
  Future<Result<SessionHistoryPage>> history({
    SessionHistoryCursor? after,
    int limit = 20,
  });

  /// The caller obtains explicit app confirmation. Removes local completed/
  /// partial history only; unresolved work blocks it. No gallery/native calls.
  Future<Result<int>> clear();
}
