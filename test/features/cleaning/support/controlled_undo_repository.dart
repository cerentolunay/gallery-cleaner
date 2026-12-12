import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/undo_repository.dart';

class ControlledUndoRepository implements UndoRepository {
  final commands = <UndoCommand>[];
  final guards = <DecisionGuard>[];
  Future<Result<UndoReceipt>> Function(UndoCommand)? onUndo;
  UndoTarget? target;
  @override
  Future<Result<UndoTarget?>> latest(String sessionId) async => Success(target);
  @override
  Future<Result<UndoReceipt>> undo(
    UndoCommand command, {
    required DecisionGuard isCurrent,
  }) async {
    commands.add(command);
    guards.add(isCurrent);
    return onUndo != null
        ? onUndo!(command)
        : Success(
            UndoReceipt(
              eventId: command.eventId,
              targetEventId: command.targetEventId,
              sequence: 1,
            ),
          );
  }
}
