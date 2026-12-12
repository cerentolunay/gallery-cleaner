import '../../../core/result.dart';
import 'decision_repository.dart';
import 'session_repository.dart';

final class ResumeCursor {
  ResumeCursor({required DateTime updatedAt, required this.sessionId})
    : updatedAt = updatedAt.toUtc();
  final DateTime updatedAt;
  final String sessionId;
}

final class ResumePage {
  ResumePage({required List<SessionPosition> items, this.nextCursor})
    : items = List.unmodifiable(items);
  final List<SessionPosition> items;
  final ResumeCursor? nextCursor;
}

final class ResumeOutcome {
  const ResumeOutcome({required this.position, required this.skipped});
  final SessionPosition position;

  /// Unavailable snapshot entries passed during this explicit action. They
  /// remain undecided and are never counted as kept, reviewed or trashed.
  final int skipped;
}

abstract interface class ResumeRepository {
  Future<Result<ResumePage>> page({ResumeCursor? after, int limit = 20});
  Future<Result<SessionPosition?>> position(String sessionId);
  Future<Result<SessionPosition>> activate(
    SessionPosition expected, {
    required DecisionGuard isCurrent,
  });

  /// Called only after a fresh, guarded gallery resolve returns Success(null).
  /// Preserve snapshot membership and NULL decision; CAS cursor/revision only.
  Future<Result<SessionPosition>> skipUnavailable(
    SessionPosition expected, {
    required DecisionGuard isCurrent,
  });
}
