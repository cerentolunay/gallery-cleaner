import '../../../core/result.dart';
import '../domain/decision_repository.dart';
import '../domain/undo_repository.dart';

/// Preparing once preserves the original target/ID through explicit retries.
final class UndoDecision {
  const UndoDecision(this.repository, this.newNonce);
  final UndoRepository repository;
  final String Function() newNonce;
  UndoCommand prepare(UndoTarget target) => UndoCommand(
    sessionId: target.sessionId,
    targetEventId: target.eventId,
    revision: target.revision,
    eventId: 'u1:${target.revision}:${newNonce()}',
  );
  Future<Result<UndoReceipt>> call(
    UndoCommand command, {
    required DecisionGuard isCurrent,
  }) => repository.undo(command, isCurrent: isCurrent);
}
