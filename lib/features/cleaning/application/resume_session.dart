import '../../../core/result.dart';
import '../../gallery/domain/gallery_permission_gateway.dart';
import '../../gallery/domain/gallery_repository.dart';
import '../../gallery/domain/media_ref.dart';
import '../domain/cleaning_session.dart';
import '../domain/decision_repository.dart';
import '../domain/resume_repository.dart';
import '../domain/session_repository.dart';

/// Explicit user resume/skip action. Every gallery read is outside SQLite;
/// durable compare-and-set fences protect the fixed snapshot and its cursor.
final class ResumeSession {
  ResumeSession({
    required this.repository,
    required this.gallery,
    required this.permissions,
  });
  final ResumeRepository repository;
  final GalleryRepository gallery;
  final GalleryPermissionGateway permissions;
  bool _running = false;

  Future<Result<ResumeOutcome>> call(
    String sessionId, {
    required DecisionGuard isCurrent,
  }) => _run(sessionId, isCurrent: isCurrent);

  Future<Result<ResumeOutcome>> skipUnavailable(
    SessionPosition expected, {
    required DecisionGuard isCurrent,
  }) => _run(expected.session.id, expected: expected, isCurrent: isCurrent);

  Future<Result<ResumeOutcome>> _run(
    String sessionId, {
    SessionPosition? expected,
    required DecisionGuard isCurrent,
  }) async {
    if (_running) return const Failed(Failure.busy);
    _running = true;
    try {
      if (!isCurrent()) return const Failed(Failure.galleryUnavailable);
      final loaded = await repository.position(sessionId);
      if (loaded is Failed<SessionPosition?>) return Failed(loaded.failure);
      final loadedPosition = (loaded as Success<SessionPosition?>).value;
      if (loadedPosition == null || loadedPosition.session.id != sessionId) {
        return const Failed(Failure.invalidSessionState);
      }
      var position = loadedPosition;
      if (expected != null &&
          (expected.session.revision != position.session.revision ||
              expected.session.cursor != position.session.cursor ||
              expected.current?.id != position.current?.id ||
              expected.session.status != position.session.status)) {
        return const Failed(Failure.staleRevision);
      }
      var skipped = 0;
      while (true) {
        if (!isCurrent()) return const Failed(Failure.galleryUnavailable);
        final permission = await permissions.check();
        if (!isCurrent() ||
            permission is! Success<GalleryPermissionAccess> ||
            !permission.value.hasAccess) {
          return const Failed(Failure.galleryUnavailable);
        }
        final status = position.session.status;
        if (status == CleaningSessionStatus.review) {
          if (expected != null && skipped == 0) {
            return const Failed(Failure.invalidSessionState);
          }
          final activated = await repository.activate(
            position,
            isCurrent: isCurrent,
          );
          return switch (activated) {
            Success<SessionPosition>(:final value) => Success(
              ResumeOutcome(position: value, skipped: skipped),
            ),
            Failed<SessionPosition>(:final failure) => Failed(failure),
          };
        }
        if (![
          CleaningSessionStatus.active,
          CleaningSessionStatus.paused,
        ].contains(status)) {
          return const Failed(Failure.invalidSessionState);
        }
        final current = position.current;
        if (current == null ||
            position.ordinal == null ||
            position.ordinal! < 0 ||
            position.ordinal! >= position.total) {
          return const Failed(Failure.invalidCursor);
        }
        final resolved = await gallery.resolve(current.id);
        if (!isCurrent() ||
            resolved is! Success<MediaRef?> ||
            (resolved.value != null && resolved.value!.id != current.id)) {
          return const Failed(Failure.galleryUnavailable);
        }
        // Permission may have changed during the resolve. Never infer removal
        // from access loss, including limited selection changes in read scope.
        final checked = await permissions.check();
        if (!isCurrent() ||
            checked is! Success<GalleryPermissionAccess> ||
            !checked.value.hasAccess ||
            checked.value.permission != permission.value.permission) {
          return const Failed(Failure.galleryUnavailable);
        }
        if (resolved.value != null) {
          if (expected != null && skipped == 0) {
            return const Failed(Failure.invalidCursor);
          }
          final activated = await repository.activate(
            position,
            isCurrent: isCurrent,
          );
          return switch (activated) {
            Success<SessionPosition>(:final value) => Success(
              ResumeOutcome(position: value, skipped: skipped),
            ),
            Failed<SessionPosition>(:final failure) => Failed(failure),
          };
        }
        final advanced = await repository.skipUnavailable(
          position,
          isCurrent: isCurrent,
        );
        if (advanced is Failed<SessionPosition>) {
          return Failed(advanced.failure);
        }
        position = (advanced as Success<SessionPosition>).value;
        skipped++;
      }
    } catch (_) {
      // No private native exception, media identity or DB path escapes.
      return const Failed(Failure.galleryUnavailable);
    } finally {
      _running = false;
    }
  }
}
