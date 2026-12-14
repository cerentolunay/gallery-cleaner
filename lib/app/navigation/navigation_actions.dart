import 'app_routes.dart';
import '../../features/cleaning/application/recent_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/result.dart';
import '../../features/cleaning/domain/session_repository.dart';
import '../../features/cleaning/session_providers.dart';
import '../../features/cleaning/domain/cleaning_session.dart';
import '../../features/gallery/gallery_permission_providers.dart';

/// Composition seams for ENG-14/21/23; no synthetic session in the product.
final navigationCleaningRepositoryProvider = Provider<SessionLifecycle?>(
  (ref) => ref.watch(sessionLifecycleProvider),
);
final navigationBlockingSessionProvider = Provider<CleaningSession?>(
  (ref) => null,
);

enum NavigationProblem { pauseFailed, resumeFailed }

final navigationActionsProvider =
    NotifierProvider<NavigationActions, NavigationProblem?>(
      NavigationActions.new,
    );

class NavigationActions extends Notifier<NavigationProblem?> {
  final _pauses = <String, Future<bool>>{};
  bool _resuming = false;
  @override
  NavigationProblem? build() => null;

  Future<bool> pause(String id) => _pauses[id] ??= _pause(id).whenComplete(() {
    _pauses.remove(id);
  });

  Future<bool> _pause(String id) async {
    final repository = ref.read(navigationCleaningRepositoryProvider);
    final revision = ref.read(galleryPermissionProvider).revision;
    if (!ref.read(galleryPermissionProvider).canRead) return true;
    var paused = false;
    try {
      if (repository != null) {
        var result = await repository.pause(id);
        if (result case Failed<CleaningSession>(:final failure)
            when failure == Failure.staleRevision ||
                failure == Failure.invalidSessionState) {
          if (!ref.mounted) return true;
          final current = ref.read(galleryPermissionProvider);
          if (!current.canRead || current.revision != revision) return true;
          final latest = await repository.load(id);
          if (!ref.mounted) return true;
          final after = ref.read(galleryPermissionProvider);
          if (!after.canRead || after.revision != revision) return true;
          if (latest case Success<CleaningSession?>(
            value: final session?,
          ) when session.id == id) {
            // A decision may have advanced the revision or finished review
            // while the admitted route still remembered an active session.
            if (session.status != CleaningSessionStatus.active) {
              paused = true;
            } else if (failure == Failure.staleRevision) {
              result = await repository.pause(id);
            }
          }
        }
        paused =
            paused ||
            (result is Success<CleaningSession> &&
                result.value.id == id &&
                result.value.status == CleaningSessionStatus.paused);
      }
    } catch (_) {
      // Never surface native/DB exception details.
    }
    if (!ref.mounted) return true;
    final permission = ref.read(galleryPermissionProvider);
    if (!permission.canRead || permission.revision != revision) return true;
    if (paused) ref.read(recentSessionProvider.notifier).remember(id);
    state = paused ? null : NavigationProblem.pauseFailed;
    return paused;
  }

  Future<CleaningSession?> resume(String id) async {
    if (_resuming ||
        !ref.read(galleryPermissionProvider).canRead ||
        blocksEditing(ref.read(navigationBlockingSessionProvider))) {
      return null;
    }
    _resuming = true;
    final revision = ref.read(galleryPermissionProvider).revision;
    final repository = ref.read(navigationCleaningRepositoryProvider);
    CleaningSession? session;
    try {
      final result = await repository?.resume(id);
      if (result is Success<CleaningSession> && result.value.id == id) {
        session = result.value;
      }
    } catch (_) {
      // The UI only receives a generic failure state.
    } finally {
      _resuming = false;
    }
    if (!ref.mounted) return null;
    final permission = ref.read(galleryPermissionProvider);
    if (!permission.canRead ||
        permission.revision != revision ||
        blocksEditing(ref.read(navigationBlockingSessionProvider))) {
      return null;
    }
    state = session == null ? NavigationProblem.resumeFailed : null;
    return session;
  }
}
