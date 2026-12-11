import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation/app_routes.dart';
import '../../../app/navigation/launch_controller.dart';
import '../../../app/navigation/navigation_actions.dart';
import '../../../core/result.dart';
import '../../cleaning/application/recent_session.dart';
import '../../cleaning/domain/session_repository.dart';
import '../../cleaning/session_providers.dart';
import '../../gallery/gallery_permission_providers.dart';

/// Only routing hints. The displayed session and count always come from the
/// application port, including when ENG-23 supplies a cold-start reference.
final class HomeSessionHint {
  const HomeSessionHint({
    this.id,
    this.blocked = false,
    this.loading = false,
    this.failed = false,
  });
  final String? id;
  final bool blocked;
  final bool loading;
  final bool failed;
}

final homeSessionHintProvider = Provider<HomeSessionHint>((ref) {
  final launch = ref.watch(launchControllerProvider);
  final blocking = ref.watch(navigationBlockingSessionProvider);
  final recent = ref.watch(recentSessionProvider);
  if (launch.isLoading) return const HomeSessionHint(loading: true);
  if (launch.hasError) return const HomeSessionHint(failed: true);
  final snapshot = launch.asData?.value;
  final blocked =
      snapshot?.unresolvedSessionId != null || blocksEditing(blocking);
  return HomeSessionHint(
    id:
        snapshot?.unresolvedSessionId ??
        (blocksEditing(blocking) ? blocking!.id : null) ??
        recent?.id ??
        snapshot?.resumableSessionId,
    blocked: blocked,
  );
});

typedef HomeSessionLookup =
    Future<Result<SessionPosition?>> Function(String id);

// Reading this seam does not open SQLite. Only a known session triggers IO.
final homeSessionLookupProvider = Provider<HomeSessionLookup>(
  (ref) =>
      (id) => ref.read(sessionControllerProvider).position(id),
);

final homeOverviewProvider = FutureProvider.autoDispose<SessionPosition?>((
  ref,
) async {
  final access = ref.watch(galleryPermissionProvider);
  final hint = ref.watch(homeSessionHintProvider);
  final lookup = ref.watch(homeSessionLookupProvider);
  if (!access.canRead || hint.loading || hint.failed || hint.id == null) {
    return null;
  }
  try {
    final result = await lookup(hint.id!);
    if (result case Success<SessionPosition?>(:final value)) {
      if (value == null) return null;
      if (value.session.id == hint.id && value.total >= 0) return value;
    }
  } catch (_) {
    // DB/native details can contain private identifiers. Never surface them.
  }
  throw StateError('Session overview unavailable');
});
