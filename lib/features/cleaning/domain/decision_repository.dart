import '../../../core/result.dart';
import '../../gallery/domain/media_id.dart';
import 'swipe_decision.dart';

/// The revision in the opaque ID binds retries to their original precondition
/// without adding a second command journal or changing the frozen v1 schema.
final class DecisionCommand {
  const DecisionCommand({
    required this.sessionId,
    required this.mediaId,
    required this.eventId,
    required this.revision,
    required this.decision,
  });
  final String sessionId;
  final MediaId mediaId;
  final String eventId;
  final int revision;
  final SwipeDecision decision;

  bool get valid =>
      sessionId.isNotEmpty &&
      revision >= 0 &&
      RegExp('^d1:$revision:[0-9a-f]{32}\$').hasMatch(eventId);
}

final class DecisionReceipt {
  const DecisionReceipt({required this.eventId, required this.sequence});
  final String eventId;
  final int sequence;
}

/// A synchronous commit fence; it must not perform IO inside the transaction.
typedef DecisionGuard = bool Function();

abstract interface class DecisionRepository {
  Future<Result<DecisionReceipt>> record(
    DecisionCommand command, {
    required DecisionGuard isCurrent,
  });
}
