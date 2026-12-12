import '../../../core/result.dart';
import '../../gallery/domain/media_id.dart';
import 'decision_repository.dart';
import 'swipe_decision.dart';

final class UndoTarget {
  const UndoTarget({
    required this.sessionId,
    required this.eventId,
    required this.mediaId,
    required this.ordinal,
    required this.revision,
    required this.decision,
    required this.previousDecision,
  });
  final String sessionId, eventId;
  final MediaId mediaId;
  final int ordinal, revision;
  final SwipeDecision decision;
  final SwipeDecision? previousDecision;
}

final class UndoCommand {
  const UndoCommand({
    required this.sessionId,
    required this.targetEventId,
    required this.eventId,
    required this.revision,
  });
  final String sessionId, targetEventId, eventId;
  final int revision;
  bool get valid =>
      sessionId.isNotEmpty &&
      targetEventId.isNotEmpty &&
      revision >= 0 &&
      RegExp('^u1:$revision:[0-9a-f]{32}\$').hasMatch(eventId);
}

final class UndoReceipt {
  const UndoReceipt({
    required this.eventId,
    required this.targetEventId,
    required this.sequence,
  });
  final String eventId, targetEventId;
  final int sequence;
}

abstract interface class UndoRepository {
  Future<Result<UndoTarget?>> latest(String sessionId);
  Future<Result<UndoReceipt>> undo(
    UndoCommand command, {
    required DecisionGuard isCurrent,
  });
}
