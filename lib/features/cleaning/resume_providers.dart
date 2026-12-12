import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/database_providers.dart';
import '../../core/clock.dart';
import '../../core/result.dart';
import '../gallery/gallery_permission_providers.dart';
import '../gallery/gallery_repository_providers.dart';
import 'application/recent_session.dart';
import 'application/resume_session.dart';
import 'data/drift_resume_repository.dart';
import 'domain/resume_repository.dart';
import 'trash_recovery_providers.dart';

final resumeRepositoryProvider = Provider<ResumeRepository>(
  (ref) => DriftResumeRepository(
    database: ref.watch(appDatabaseProvider),
    clock: const _ResumeClock(),
  ),
);

final resumeSessionProvider = Provider<ResumeSession>(
  (ref) => ResumeSession(
    repository: ref.watch(resumeRepositoryProvider),
    gallery: ref.watch(galleryRepositoryProvider),
    permissions: ref.watch(galleryPermissionGatewayProvider),
  ),
);

final savedSessionsPageProvider = FutureProvider.autoDispose
    .family<ResumePage?, ResumeCursor?>((ref, cursor) async {
      final access = ref.watch(galleryPermissionProvider);
      // These dependencies refresh read-only discovery after a local command
      // or recovery. Recovery blocks editing, not the visibility of metadata.
      ref.watch(recentSessionProvider);
      ref.watch(trashRecoveryControllerProvider);
      if (!access.canRead) return null;
      Result<ResumePage> result;
      try {
        result = await ref.watch(resumeRepositoryProvider).page(after: cursor);
      } catch (_) {
        throw StateError('Saved sessions unavailable');
      }
      if (!ref.mounted ||
          !ref.read(galleryPermissionProvider).canRead ||
          ref.read(galleryPermissionProvider).revision != access.revision) {
        return null;
      }
      return switch (result) {
        Success<ResumePage>(:final value) => value,
        Failed<ResumePage>() => throw StateError('Saved sessions unavailable'),
      };
    }, retry: (_, _) => null);

class _ResumeClock implements Clock {
  const _ResumeClock();
  @override
  DateTime now() => DateTime.now().toUtc();
}
