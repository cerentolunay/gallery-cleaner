import '../../../core/result.dart';
import '../domain/cleaning_session.dart';
import '../domain/decision_repository.dart';
import '../domain/session_repository.dart';
import '../domain/swipe_decision.dart';

/// One command is prepared per user attempt and reused after uncertain storage
/// failure. Only the repository's committed receipt acknowledges a decision.
final class RecordDecision {
  const RecordDecision(this.repository, this.newNonce);
  final DecisionRepository repository;
  final String Function() newNonce;

  DecisionCommand? prepare(SessionPosition position, SwipeDecision decision) {
    if (position.session.status != CleaningSessionStatus.active ||
        position.current == null ||
        position.ordinal == null) {
      return null;
    }
    return DecisionCommand(
      sessionId: position.session.id,
      mediaId: position.current!.id,
      eventId: 'd1:${position.session.revision}:${newNonce()}',
      revision: position.session.revision,
      decision: decision,
    );
  }

  Future<Result<DecisionReceipt>> call(
    DecisionCommand command, {
    required DecisionGuard isCurrent,
  }) => repository.record(command, isCurrent: isCurrent);
}
