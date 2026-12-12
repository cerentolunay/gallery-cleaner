import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import '../../../core/result.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../gallery/domain/gallery_filter.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import '../domain/cleaning_session.dart';
import '../domain/decision_repository.dart';
import '../domain/resume_repository.dart';
import '../domain/session_repository.dart';

final class DriftResumeRepository implements ResumeRepository {
  const DriftResumeRepository({required this.database, required this.clock});
  final AppDatabase database;
  final Clock clock;

  @override
  Future<Result<ResumePage>> page({ResumeCursor? after, int limit = 20}) async {
    if (limit < 1 || limit > 50 || after?.sessionId.isEmpty == true) {
      return const Failed(Failure.invalidCursor);
    }
    try {
      return await database.transaction(() async {
        final rows = await database
            .customSelect(
              "SELECT id FROM cleaning_session WHERE status IN ('active','paused','review') "
              '${after == null ? '' : 'AND (updated_at < ? OR (updated_at = ? AND id < ?)) '}'
              'ORDER BY updated_at DESC,id DESC LIMIT ?',
              variables: [
                if (after != null) ...[
                  Variable<int>(after.updatedAt.millisecondsSinceEpoch),
                  Variable<int>(after.updatedAt.millisecondsSinceEpoch),
                  Variable<String>(after.sessionId),
                ],
                Variable<int>(limit + 1),
              ],
            )
            .get();
        final items = <SessionPosition>[];
        for (final row in rows.take(limit)) {
          final position = await _position(row.read<String>('id'));
          if (position == null) {
            throw const _ResumeFailure(Failure.invalidSessionState);
          }
          items.add(position);
        }
        return Success(
          ResumePage(
            items: items,
            nextCursor: rows.length <= limit || items.isEmpty
                ? null
                : ResumeCursor(
                    updatedAt: items.last.session.updatedAt,
                    sessionId: items.last.session.id,
                  ),
          ),
        );
      });
    } on _ResumeFailure catch (failure) {
      return Failed(failure.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  @override
  Future<Result<SessionPosition?>> position(String sessionId) async {
    try {
      return Success(await database.transaction(() => _position(sessionId)));
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  @override
  Future<Result<SessionPosition>> activate(
    SessionPosition expected, {
    required DecisionGuard isCurrent,
  }) => _change(expected, isCurrent: isCurrent, skip: false);

  @override
  Future<Result<SessionPosition>> skipUnavailable(
    SessionPosition expected, {
    required DecisionGuard isCurrent,
  }) => _change(expected, isCurrent: isCurrent, skip: true);

  Future<Result<SessionPosition>> _change(
    SessionPosition expected, {
    required DecisionGuard isCurrent,
    required bool skip,
  }) async {
    try {
      return await database.transaction(() async {
        _fence(isCurrent);
        final current = await _position(expected.session.id);
        if (current == null) {
          throw const _ResumeFailure(Failure.invalidSessionState);
        }
        final session = current.session;
        if (session.revision != expected.session.revision ||
            session.cursor != expected.session.cursor ||
            session.status != expected.session.status ||
            current.current?.id != expected.current?.id ||
            current.total != expected.total ||
            current.ordinal != expected.ordinal) {
          throw const _ResumeFailure(Failure.staleRevision);
        }
        final blocked = await database
            .customSelect(
              'SELECT EXISTS(SELECT 1 FROM trash_operation WHERE finished_at IS NULL OR session_id=?) '
              "OR EXISTS(SELECT 1 FROM cleaning_session WHERE status IN ('executing','recoveryRequired')) AS blocked",
              variables: [Variable<String>(session.id)],
            )
            .getSingle();
        if (blocked.read<int>('blocked') != 0) {
          throw const _ResumeFailure(Failure.busy);
        }
        _fence(isCurrent);
        if (!skip && session.status == CleaningSessionStatus.review) {
          return Success(current);
        }
        if (![
          CleaningSessionStatus.active,
          CleaningSessionStatus.paused,
        ].contains(session.status)) {
          throw const _ResumeFailure(Failure.invalidSessionState);
        }
        final cursor = session.cursor;
        if (cursor == null ||
            current.current == null ||
            current.ordinal != cursor ||
            cursor < 0 ||
            cursor >= current.total) {
          throw const _ResumeFailure(Failure.invalidCursor);
        }
        final membership = await database
            .customSelect(
              'SELECT decision FROM session_item WHERE session_id=? AND ordinal=?',
              variables: [Variable<String>(session.id), Variable<int>(cursor)],
            )
            .getSingle();
        if (membership.readNullable<String>('decision') != null) {
          throw const _ResumeFailure(Failure.invalidCursor);
        }
        if (!skip && session.status == CleaningSessionStatus.active) {
          _fence(isCurrent);
          return Success(current);
        }
        int? nextCursor = cursor;
        var nextStatus = 'active';
        if (skip) {
          final next = await database
              .customSelect(
                'SELECT ordinal FROM session_item WHERE session_id=? AND ordinal>? '
                'AND decision IS NULL ORDER BY ordinal LIMIT 1',
                variables: [
                  Variable<String>(session.id),
                  Variable<int>(cursor),
                ],
              )
              .get();
          nextCursor = next.isEmpty ? null : next.single.read<int>('ordinal');
          nextStatus = nextCursor == null ? 'review' : session.status.name;
        }
        _fence(isCurrent);
        final changed =
            await (database.update(database.cleaningSessions)..where(
                  (row) =>
                      row.id.equals(session.id) &
                      row.revision.equals(session.revision) &
                      row.status.equals(session.status.name) &
                      row.cursor.equals(cursor),
                ))
                .write(
                  CleaningSessionsCompanion(
                    cursor: Value(nextCursor),
                    status: Value(nextStatus),
                    revision: Value(session.revision + 1),
                    updatedAt: Value(clock.now().toUtc()),
                  ),
                );
        if (changed != 1) throw const _ResumeFailure(Failure.staleRevision);
        _fence(isCurrent);
        final result = await _position(session.id);
        _fence(isCurrent);
        if (result == null) {
          throw const _ResumeFailure(Failure.invalidSessionState);
        }
        return Success(result);
      });
    } on _ResumeFailure catch (failure) {
      return Failed(failure.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  Future<SessionPosition?> _position(String id) async {
    final row = await (database.select(
      database.cleaningSessions,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final filter = jsonDecode(row.filterJson) as Map<String, dynamic>;
    if ((filter['version'] ?? 1) != 1) {
      throw const FormatException('Unsupported filter');
    }
    DateTime? date(Object? value) =>
        value == null ? null : DateTime.parse(value as String).toUtc();
    final session = CleaningSession(
      id: row.id,
      status: CleaningSessionStatus.values.byName(row.status),
      revision: row.revision,
      filter: GalleryFilter(
        albumId: filter['albumId'] as String?,
        startInclusive: date(filter['startInclusive']),
        endExclusive: date(filter['endExclusive']),
      ),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      cursor: row.cursor,
    );
    final count = await database
        .customSelect(
          'SELECT COUNT(*) AS n FROM session_item WHERE session_id=?',
          variables: [Variable<String>(id)],
        )
        .getSingle();
    MediaRef? media;
    if (row.cursor != null) {
      final items = await database
          .customSelect(
            'SELECT m.* FROM session_item s JOIN media_ref m ON m.id=s.media_id WHERE s.session_id=? AND s.ordinal=? LIMIT 1',
            variables: [Variable<String>(id), Variable<int>(row.cursor!)],
          )
          .get();
      if (items.isNotEmpty) {
        final item = items.single;
        final capturedAt = item.readNullable<int>('captured_at');
        final favorite = item.readNullable<int>('favorite');
        media = MediaRef(
          id: MediaId(
            platform: MediaPlatform.values.byName(
              item.read<String>('platform'),
            ),
            nativeId: item.read<String>('native_id'),
            volume: item.read<String>('volume'),
          ),
          capturedAt: capturedAt == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(capturedAt, isUtc: true),
          width: item.readNullable<int>('width'),
          height: item.readNullable<int>('height'),
          bytes: item.readNullable<int>('bytes'),
          isFavorite: favorite == null ? null : favorite != 0,
        );
      }
    }
    return SessionPosition(
      session: session,
      current: media,
      ordinal: media == null ? null : row.cursor,
      total: count.read<int>('n'),
    );
  }

  static void _fence(DecisionGuard guard) {
    if (!guard()) throw const _ResumeFailure(Failure.galleryUnavailable);
  }
}

final class _ResumeFailure implements Exception {
  const _ResumeFailure(this.failure);
  final Failure failure;
}
