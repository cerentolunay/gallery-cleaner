import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/clock.dart';
import '../../../core/result.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../../infrastructure/database/snapshot_staging_database.dart';
import '../../gallery/domain/asset_page.dart';
import '../../gallery/domain/gallery_filter.dart';
import '../../gallery/domain/gallery_repository.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import '../../gallery/domain/permission_state.dart';
import '../domain/cleaning_session.dart';
import '../domain/session_repository.dart';

/// Builds a metadata-only snapshot on disk before publishing it atomically.
/// Gallery reads and access checks never run inside the product transaction.
final class DriftSessionRepository implements SessionRepository {
  DriftSessionRepository({
    required this.database,
    required this.staging,
    required this.gallery,
    required this.clock,
    required this.newId,
  });

  static const pageSize = 50;

  final AppDatabase database;
  final SnapshotStagingDatabase staging;
  final GalleryRepository gallery;
  final Clock clock;
  final String Function() newId;

  @override
  Future<Result<CleaningSession>> start(
    GalleryFilter filter, {
    SnapshotCancellation? cancellation,
    void Function(int prepared)? onProgress,
  }) async {
    if (cancellation?.isCancelled ?? false) {
      return const Failed(Failure.cancelled);
    }
    // The staging owner outlives repositories rebuilt for permission changes.
    if (!staging.tryAcquireSnapshot()) return const Failed(Failure.busy);

    final guard = _SnapshotGuard(cancellation);
    StreamSubscription<void>? subscription;
    try {
      try {
        subscription = gallery.observeChanges().listen(
          (_) => guard.invalidate(),
          onError: (Object _, StackTrace _) => guard.invalidate(),
        );
      } catch (_) {
        throw const _SnapshotFailure(Failure.galleryUnavailable);
      }

      // Also removes metadata left by an interrupted previous process. No
      // product row is visible until all pages have been prepared successfully.
      await staging.customStatement('DELETE FROM snapshot_staging_item');
      guard.check();
      if (await _hasStartBlocker()) {
        throw const _SnapshotFailure(Failure.busy);
      }
      guard.check();
      final access = await _permission(guard);
      var prepared = 0;
      MediaId? cursor;
      while (true) {
        final page = await _page(filter, cursor, guard);
        if (page.items.length > pageSize ||
            (page.items.isEmpty && page.nextCursor != null)) {
          throw const _SnapshotFailure(Failure.invalidCursor);
        }

        // At most one source page is retained in Dart. A canonical unique key
        // and cursor history in the disk staging DB cover the complete gallery.
        final unique = <MediaId, MediaRef>{};
        for (final media in page.items) {
          if (!filter.matchesCaptureTime(media.capturedAt)) {
            throw const _SnapshotFailure(Failure.invalidCursor);
          }
          unique.putIfAbsent(media.id, () => media);
        }
        final next = page.nextCursor;
        if (next != null && !unique.containsKey(next)) {
          throw const _SnapshotFailure(Failure.invalidCursor);
        }
        final added = await _stagePage(unique.values, prepared);
        prepared += added;
        guard.check();
        if (next != null) {
          // Each continuation identity may be consumed only once, including
          // non-adjacent cycles. This needs no gallery-wide cursor set in RAM.
          final consumed = await staging.customUpdate(
            'UPDATE snapshot_staging_item SET cursor_consumed = 1 '
            'WHERE platform = ? AND native_id = ? AND volume = ? '
            'AND cursor_consumed = 0',
            variables: _identityVariables(next),
          );
          if (consumed != 1 || added == 0) {
            throw const _SnapshotFailure(Failure.invalidCursor);
          }
        }
        guard.check();
        onProgress?.call(prepared);
        guard.check();
        if (next == null) break;
        cursor = next;
      }
      if (prepared == 0) throw const _SnapshotFailure(Failure.emptySelection);
      if (await _permission(guard) != access) {
        throw const _SnapshotFailure(Failure.galleryUnavailable);
      }
      guard.check();
      final sessionId = newId();
      final now = clock.now().toUtc();
      final session = await database.transaction(() async {
        guard.check();
        // Another workflow may have started while the gallery was enumerated.
        if (await _hasStartBlocker()) {
          throw const _SnapshotFailure(Failure.busy);
        }
        guard.check();
        await database
            .into(database.cleaningSessions)
            .insert(
              CleaningSessionsCompanion.insert(
                id: sessionId,
                status: 'paused',
                filterJson: _encodeFilter(filter),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await _copySnapshot(sessionId, now, guard);
        guard.check();
        await (database.update(
          database.cleaningSessions,
        )..where((table) => table.id.equals(sessionId))).write(
          const CleaningSessionsCompanion(
            status: Value('active'),
            cursor: Value(0),
          ),
        );
        // Cooperative commit fence. Cancellation after the successful SQLite
        // commit must never report failure for an already persisted snapshot.
        guard.check();
        return CleaningSession(
          id: sessionId,
          filter: filter,
          status: CleaningSessionStatus.active,
          revision: 0,
          createdAt: now,
          updatedAt: now,
          cursor: 0,
        );
      });
      return Success(session);
    } on _SnapshotFailure catch (failure) {
      return Failed(failure.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    } finally {
      // Cleanup must not turn a committed session into an apparent failure.
      // A failed transient cleanup is retried before the next preparation.
      try {
        await subscription?.cancel();
      } catch (_) {
        // No sensitive identifiers or native errors are logged.
      }
      try {
        await staging.customStatement('DELETE FROM snapshot_staging_item');
      } catch (_) {
        // No product data is stored in this transient database.
      }
      staging.releaseSnapshot();
    }
  }

  Future<PermissionState> _permission(_SnapshotGuard guard) async {
    guard.check();
    Result<PermissionState> result;
    try {
      result = await gallery.permission();
    } catch (_) {
      guard.check();
      throw const _SnapshotFailure(Failure.galleryUnavailable);
    }
    guard.check();
    if (result case Success<PermissionState>(:final value)) {
      if (value == PermissionState.authorized ||
          value == PermissionState.limited) {
        return value;
      }
    }
    throw const _SnapshotFailure(Failure.galleryUnavailable);
  }

  Future<AssetPage> _page(
    GalleryFilter filter,
    MediaId? cursor,
    _SnapshotGuard guard,
  ) async {
    guard.check();
    Result<AssetPage> result;
    try {
      result = await gallery.pageAssets(
        filter: filter,
        cursor: cursor,
        limit: pageSize,
      );
    } catch (_) {
      guard.check();
      throw const _SnapshotFailure(Failure.galleryUnavailable);
    }
    guard.check();
    return switch (result) {
      Success<AssetPage>(:final value) => value,
      Failed<AssetPage>(:final failure) => throw _SnapshotFailure(failure),
    };
  }

  Future<bool> _hasStartBlocker() async {
    final row = await database
        .customSelect(
          'SELECT EXISTS(SELECT 1 FROM trash_operation WHERE finished_at IS NULL) '
          'OR EXISTS(SELECT 1 FROM cleaning_session '
          "WHERE status IN ('executing', 'recoveryRequired')) AS blocked",
        )
        .getSingle();
    return row.read<int>('blocked') != 0;
  }

  Future<int> _stagePage(Iterable<MediaRef> page, int prepared) async {
    final items = page.toList(growable: false);
    if (items.isEmpty) return 0;
    final existing = await _selectIdentities(
      staging,
      'snapshot_staging_item',
      items.map((item) => item.id),
    );
    final seen = existing.map(_identityFromRow).toSet();
    var added = 0;
    await staging.batch((batch) {
      for (final media in items) {
        if (seen.contains(media.id)) continue;
        batch.customStatement(
          'INSERT INTO snapshot_staging_item '
          '(ordinal, platform, native_id, volume, captured_at, width, height, '
          'bytes, favorite) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            prepared + added,
            media.id.platform.name,
            media.id.nativeId,
            media.id.volume,
            media.capturedAt?.millisecondsSinceEpoch,
            media.width,
            media.height,
            media.bytes,
            _sqlBool(media.isFavorite),
          ],
        );
        added++;
      }
    });
    return added;
  }

  Future<void> _copySnapshot(
    String sessionId,
    DateTime now,
    _SnapshotGuard guard,
  ) async {
    _StagedMedia? boundary;
    var ordinal = 0;
    while (true) {
      guard.check();
      final page = await _orderedStagePage(boundary);
      guard.check();
      if (page.isEmpty) break;
      final parents = await _selectIdentities(
        database,
        'media_ref',
        page.map((item) => item.id),
      );
      final parentIds = {
        for (final row in parents)
          _identityFromRow(row): row.read<String>('id'),
      };
      guard.check();
      await database.batch((batch) {
        for (final media in page) {
          // Never replace a canonical parent ID already referenced elsewhere.
          final id = parentIds[media.id] ?? _canonicalId(media.id);
          batch.customStatement(
            'INSERT INTO media_ref (id, platform, native_id, volume, captured_at, '
            'width, height, bytes, favorite, last_seen_at) '
            'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?) '
            'ON CONFLICT(platform, native_id, volume) DO UPDATE SET '
            'captured_at = excluded.captured_at, width = excluded.width, '
            'height = excluded.height, bytes = excluded.bytes, '
            'favorite = excluded.favorite, last_seen_at = excluded.last_seen_at',
            [
              id,
              media.id.platform.name,
              media.id.nativeId,
              media.id.volume,
              media.capturedAt,
              media.width,
              media.height,
              media.bytes,
              media.favorite,
              now.millisecondsSinceEpoch,
            ],
          );
          batch.customStatement(
            'INSERT INTO session_item (session_id, media_id, ordinal) '
            'VALUES (?, ?, ?)',
            [sessionId, id, ordinal++],
          );
        }
      });
      boundary = page.last;
    }
    database.markTablesUpdated([database.mediaRefs, database.sessionItems]);
  }

  Future<List<_StagedMedia>> _orderedStagePage(_StagedMedia? after) async {
    final variables = <Variable<Object>>[];
    var where = '';
    if (after != null) {
      if (after.capturedAt case final capturedAt?) {
        where =
            'WHERE captured_at < ? OR captured_at IS NULL OR '
            '(captured_at = ? AND (platform, volume, native_id) > (?, ?, ?)) ';
        variables.addAll([
          Variable<int>(capturedAt),
          Variable<int>(capturedAt),
        ]);
      } else {
        where =
            'WHERE captured_at IS NULL '
            'AND (platform, volume, native_id) > (?, ?, ?) ';
      }
      variables.addAll([
        Variable<String>(after.id.platform.name),
        Variable<String>(after.id.volume),
        Variable<String>(after.id.nativeId),
      ]);
    }
    // Both supported platform names sort in MediaPlatform declaration order.
    // SQLite DESC places unknown (NULL) capture times after known dates.
    final rows = await staging
        .customSelect(
          'SELECT platform, native_id, volume, captured_at, width, height, bytes, '
          'favorite FROM snapshot_staging_item ${where}ORDER BY captured_at DESC, '
          'platform ASC, volume ASC, native_id ASC LIMIT $pageSize',
          variables: variables,
        )
        .get();
    return rows.map(_StagedMedia.fromRow).toList(growable: false);
  }

  @override
  Future<Result<CleaningSession?>> load(String sessionId) async {
    try {
      final row = await _sessionRow(sessionId);
      return Success(row == null ? null : _session(row));
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  @override
  Future<Result<SessionPosition?>> position(String sessionId) async {
    try {
      return await database.transaction(() async {
        final row = await _sessionRow(sessionId);
        if (row == null) return const Success<SessionPosition?>(null);
        final session = _session(row);
        final count = await database
            .customSelect(
              'SELECT COUNT(*) AS total FROM session_item WHERE session_id = ?',
              variables: [Variable<String>(sessionId)],
            )
            .getSingle();
        final total = count.read<int>('total');
        final cursor = session.cursor;
        MediaRef? media;
        if (cursor != null) {
          final rows = await database
              .customSelect(
                'SELECT m.* FROM session_item AS s '
                'JOIN media_ref AS m ON m.id = s.media_id '
                'WHERE s.session_id = ? AND s.ordinal = ? LIMIT 1',
                variables: [Variable<String>(sessionId), Variable<int>(cursor)],
              )
              .get();
          if (rows.isNotEmpty) media = _media(rows.single);
        }
        return Success<SessionPosition?>(
          SessionPosition(
            session: session,
            current: media,
            ordinal: media == null ? null : cursor,
            total: total,
          ),
        );
      });
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  @override
  Future<Result<CleaningSession>> transition(
    String sessionId,
    SessionTransition command, {
    required int expectedRevision,
  }) async {
    try {
      return await database.transaction(() async {
        final row = await _sessionRow(sessionId);
        if (row == null) {
          return const Failed<CleaningSession>(Failure.invalidSessionState);
        }
        final session = _session(row);
        if (session.revision != expectedRevision) {
          return const Failed<CleaningSession>(Failure.staleRevision);
        }
        final blocked = await database
            .customSelect(
              'SELECT 1 FROM trash_operation '
              'WHERE session_id = ? AND finished_at IS NULL LIMIT 1',
              variables: [Variable<String>(sessionId)],
            )
            .get();
        if (blocked.isNotEmpty) {
          return const Failed<CleaningSession>(Failure.busy);
        }
        final next = SessionTransitionPolicy.next(session.status, command);
        if (next == null) {
          return const Failed<CleaningSession>(Failure.invalidSessionState);
        }
        if (next == session.status) return Success<CleaningSession>(session);
        final updatedAt = clock.now().toUtc();
        final updated =
            await (database.update(database.cleaningSessions)..where(
                  (table) =>
                      table.id.equals(sessionId) &
                      table.revision.equals(expectedRevision),
                ))
                .write(
                  CleaningSessionsCompanion(
                    status: Value(next.name),
                    revision: Value(expectedRevision + 1),
                    updatedAt: Value(updatedAt),
                  ),
                );
        if (updated != 1) {
          return const Failed<CleaningSession>(Failure.staleRevision);
        }
        return Success<CleaningSession>(
          CleaningSession(
            id: session.id,
            filter: session.filter,
            status: next,
            revision: expectedRevision + 1,
            createdAt: session.createdAt,
            updatedAt: updatedAt,
            cursor: session.cursor,
          ),
        );
      });
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }

  Future<CleaningSessionRow?> _sessionRow(String sessionId) => (database.select(
    database.cleaningSessions,
  )..where((table) => table.id.equals(sessionId))).getSingleOrNull();

  static CleaningSession _session(CleaningSessionRow row) => CleaningSession(
    id: row.id,
    filter: _decodeFilter(row.filterJson),
    status: CleaningSessionStatus.values.byName(row.status),
    revision: row.revision,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    cursor: row.cursor,
  );

  static MediaRef _media(QueryRow row) => MediaRef(
    id: _identityFromRow(row),
    capturedAt: _date(row.readNullable<int>('captured_at')),
    width: row.readNullable<int>('width'),
    height: row.readNullable<int>('height'),
    bytes: row.readNullable<int>('bytes'),
    isFavorite: switch (row.readNullable<int>('favorite')) {
      null => null,
      final value => value != 0,
    },
  );

  static String _encodeFilter(GalleryFilter filter) => jsonEncode({
    'version': 1,
    'albumId': filter.albumId,
    'startInclusive': filter.startInclusive?.toIso8601String(),
    'endExclusive': filter.endExclusive?.toIso8601String(),
  });

  static GalleryFilter _decodeFilter(String encoded) {
    final json = jsonDecode(encoded) as Map<String, dynamic>;
    if ((json['version'] ?? 1) != 1) {
      throw const FormatException('Unsupported session filter version');
    }
    return GalleryFilter(
      albumId: json['albumId'] as String?,
      startInclusive: _filterDate(json['startInclusive']),
      endExclusive: _filterDate(json['endExclusive']),
    );
  }

  static DateTime? _filterDate(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toUtc();

  static DateTime? _date(int? millis) => millis == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);

  static int? _sqlBool(bool? value) => value == null ? null : (value ? 1 : 0);

  static String _canonicalId(MediaId id) =>
      jsonEncode([id.platform.name, id.volume, id.nativeId]);

  static MediaId _identityFromRow(QueryRow row) => MediaId(
    platform: MediaPlatform.values.byName(row.read<String>('platform')),
    nativeId: row.read<String>('native_id'),
    volume: row.read<String>('volume'),
  );

  static List<Variable<Object>> _identityVariables(MediaId id) => [
    Variable<String>(id.platform.name),
    Variable<String>(id.nativeId),
    Variable<String>(id.volume),
  ];

  static Future<List<QueryRow>> _selectIdentities(
    GeneratedDatabase database,
    String table,
    Iterable<MediaId> identities,
  ) {
    final predicates = <String>[];
    final variables = <Variable<Object>>[];
    for (final id in identities) {
      predicates.add('(platform = ? AND native_id = ? AND volume = ?)');
      variables.addAll(_identityVariables(id));
    }
    // Table names are private literals, while every identity is bound data.
    return database
        .customSelect(
          'SELECT * FROM $table WHERE ${predicates.join(' OR ')}',
          variables: variables,
        )
        .get();
  }
}

final class _StagedMedia {
  _StagedMedia.fromRow(QueryRow row)
    : id = DriftSessionRepository._identityFromRow(row),
      capturedAt = row.readNullable<int>('captured_at'),
      width = row.readNullable<int>('width'),
      height = row.readNullable<int>('height'),
      bytes = row.readNullable<int>('bytes'),
      favorite = row.readNullable<int>('favorite');

  final MediaId id;
  final int? capturedAt;
  final int? width;
  final int? height;
  final int? bytes;
  final int? favorite;
}

final class _SnapshotGuard {
  _SnapshotGuard(this.cancellation);

  final SnapshotCancellation? cancellation;
  bool _invalidated = false;

  void invalidate() => _invalidated = true;

  void check() {
    if (cancellation?.isCancelled ?? false) {
      throw const _SnapshotFailure(Failure.cancelled);
    }
    if (_invalidated) {
      throw const _SnapshotFailure(Failure.galleryUnavailable);
    }
  }
}

final class _SnapshotFailure implements Exception {
  const _SnapshotFailure(this.failure);
  final Failure failure;
}
