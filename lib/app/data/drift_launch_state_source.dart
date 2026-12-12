import '../../core/result.dart';
import '../../infrastructure/database/app_database.dart';
import '../navigation/launch_state_source.dart';

/// Startup is a metadata projection only. It never activates a session, reads
/// photos, asks for permission, or reconciles/submits an OS request.
final class DriftLaunchStateSource implements LaunchStateSource {
  const DriftLaunchStateSource({required this.database, required this.welcome});
  final AppDatabase database;
  final LaunchStateSource welcome;

  @override
  Future<Result<LaunchSnapshot>> load() async {
    try {
      final onboarding = await welcome.load();
      if (onboarding is Failed<LaunchSnapshot>) {
        return Failed(onboarding.failure);
      }
      final completed =
          (onboarding as Success<LaunchSnapshot>).value.welcomeCompleted;
      return await database.transaction(() async {
        final pending = await database
            .customSelect(
              'SELECT s.id FROM cleaning_session s '
              "WHERE s.status IN ('executing','recoveryRequired') "
              'OR EXISTS(SELECT 1 FROM trash_operation o '
              'WHERE o.session_id=s.id AND o.finished_at IS NULL) '
              'ORDER BY s.updated_at DESC,s.id DESC LIMIT 1',
              readsFrom: {database.cleaningSessions, database.trashOperations},
            )
            .get();
        final resumable = await database
            .customSelect(
              "SELECT id FROM cleaning_session WHERE status IN ('active','paused','review') "
              'ORDER BY updated_at DESC,id DESC LIMIT 1',
              readsFrom: {database.cleaningSessions},
            )
            .get();
        return Success(
          LaunchSnapshot(
            welcomeCompleted: completed,
            resumableSessionId: resumable.isEmpty
                ? null
                : resumable.single.read<String>('id'),
            unresolvedSessionId: pending.isEmpty
                ? null
                : pending.single.read<String>('id'),
          ),
        );
      });
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  @override
  Future<Result<void>> completeWelcome() => welcome.completeWelcome();
}
