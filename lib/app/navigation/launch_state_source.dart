import '../../core/result.dart';

/// Read-only startup projection. Session state remains owned by CleaningRepository.
final class LaunchSnapshot {
  const LaunchSnapshot({
    required this.welcomeCompleted,
    this.resumableSessionId,
    this.unresolvedSessionId,
  });
  final bool welcomeCompleted;
  final String? resumableSessionId;
  final String? unresolvedSessionId;
}

abstract interface class LaunchStateSource {
  Future<Result<LaunchSnapshot>> load();
  Future<Result<void>> completeWelcome();
}

/// Temporary process-local adapter. Durable onboarding/session discovery is
/// supplied by ENG-25/ENG-23; this does not claim cross-process persistence.
final class MemoryLaunchStateSource implements LaunchStateSource {
  bool _completed = false;
  @override
  Future<Result<LaunchSnapshot>> load() async =>
      Success(LaunchSnapshot(welcomeCompleted: _completed));
  @override
  Future<Result<void>> completeWelcome() async {
    _completed = true;
    return const Success(null);
  }
}
