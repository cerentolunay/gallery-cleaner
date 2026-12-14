import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../../platform/trash_channel.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import '../domain/eng21_fixture_port.dart';
import '../domain/review_repository.dart';
import '../domain/trash_operation_repository.dart';

/// Receives a dedicated acceptance DB, never openAppDatabaseConnection().
final class AndroidEng21FixtureStore implements Eng21FixturePort {
  AndroidEng21FixtureStore({
    required this.database,
    this.channel = const MethodChannel('gallery_cleaner/eng21_fixtures.v1'),
  });
  final AppDatabase database;
  final MethodChannel channel;
  Set<MediaId> _catalog = {};
  List<MediaId> _ordered = const [];
  @override
  bool contains(MediaId id) => _catalog.contains(id);
  @override
  Future<List<MediaId>?> catalog({
    bool prepare = false,
    bool verify = false,
  }) async {
    final raw = await channel.invokeMapMethod<String, Object?>(
      prepare
          ? 'prepare'
          : verify
          ? 'validate'
          : 'catalog',
    );
    if (raw == null) {
      _catalog = {};
      _ordered = const [];
      return null;
    }
    final refs = raw['refs'];
    if (refs is! List || refs.length != 201) {
      throw StateError('Invalid synthetic catalog');
    }
    final ids = <MediaId>[];
    for (final entry in refs) {
      if (entry is! Map ||
          entry['platform'] != 'android' ||
          entry['nativeId'] is! String ||
          entry['volume'] != 'external_primary') {
        throw StateError('Invalid synthetic catalog');
      }
      final physical = MediaId(
        platform: MediaPlatform.android,
        nativeId: entry['nativeId'] as String,
        volume: 'external_primary',
      );
      if (!TrashChannel.validRef(physical)) {
        throw StateError('Invalid synthetic catalog');
      }
      // DeviceGalleryRepository uses the aggregate MediaStore Images identity.
      ids.add(
        MediaId(
          platform: MediaPlatform.android,
          nativeId: physical.nativeId,
          volume: 'external',
        ),
      );
    }
    if (ids.toSet().length != 201) {
      throw StateError('Invalid synthetic catalog');
    }
    _catalog = ids.toSet();
    _ordered = List.unmodifiable(ids);
    return List.unmodifiable(ids);
  }

  static String _key(MediaId id) =>
      jsonEncode([id.platform.name, id.volume, id.nativeId]);
  @override
  Future<ReviewSnapshot> stage(Eng21Scenario scenario, List<MediaRef> media) =>
      database.transaction(() async {
        if (media.length != scenario.count ||
            media.map((m) => m.id).toSet().length != media.length ||
            media.any((m) => !contains(m.id) || m.isFavorite != false)) {
          throw StateError('Synthetic scope not verified');
        }
        final expected = scenario == Eng21Scenario.completeRemaining
            ? _ordered.skip(100).toList()
            : _ordered;
        final progress = await inspect();
        if (progress.next != scenario ||
            expected.length != media.length ||
            List.generate(
              media.length,
              (i) => expected[i] != media[i].id,
            ).any((v) => v)) {
          throw StateError('Synthetic scenario order changed');
        }
        if ((await inspect()).pending) {
          throw StateError('Pending operation preserved');
        }
        final prior = await (database.select(
          database.cleaningSessions,
        )..where((t) => t.id.equals(scenario.sessionId))).getSingleOrNull();
        if (prior != null) {
          if (prior.status != 'review') {
            throw StateError('Scenario already submitted');
          }
          final operations = await (database.select(
            database.trashOperations,
          )..where((t) => t.sessionId.equals(scenario.sessionId))).get();
          if (operations.isNotEmpty) {
            throw StateError('Scenario already submitted');
          }
          final rows = await _members(scenario.sessionId);
          if (rows.length != media.length ||
              List.generate(
                rows.length,
                (i) => _id(rows[i]) != media[i].id,
              ).any((v) => v)) {
            throw StateError('Synthetic scope changed');
          }
          return _snapshot(scenario, prior.revision, media);
        }
        final now = DateTime.now().toUtc();
        await database
            .into(database.cleaningSessions)
            .insert(
              CleaningSessionsCompanion.insert(
                id: scenario.sessionId,
                status: 'review',
                filterJson: jsonEncode({
                  'version': 1,
                  'albumId': 'ENG21-synthetic-only',
                  'startInclusive': null,
                  'endExclusive': null,
                }),
                createdAt: now,
                updatedAt: now,
              ),
            );
        for (var i = 0; i < media.length; i++) {
          final m = media[i];
          await database
              .into(database.mediaRefs)
              .insertOnConflictUpdate(
                MediaRefsCompanion.insert(
                  id: _key(m.id),
                  platform: m.id.platform.name,
                  nativeId: m.id.nativeId,
                  volume: Value(m.id.volume),
                  capturedAt: Value(m.capturedAt),
                  width: Value(m.width),
                  height: Value(m.height),
                  bytes: Value(m.bytes),
                  favorite: const Value(false),
                  lastSeenAt: now,
                ),
              );
          await database
              .into(database.sessionItems)
              .insert(
                SessionItemsCompanion.insert(
                  sessionId: scenario.sessionId,
                  mediaId: _key(m.id),
                  ordinal: i,
                  decision: const Value('candidate'),
                ),
              );
        }
        return _snapshot(scenario, 0, media);
      });
  static ReviewSnapshot _snapshot(
    Eng21Scenario s,
    int revision,
    List<MediaRef> media,
  ) => ReviewSnapshot(
    sessionId: s.sessionId,
    revision: revision,
    media: media.map((m) => m.id).toList(),
    knownBytes: media.fold(0, (n, m) => n + (m.bytes ?? 0)),
    unknownSizes: media.where((m) => m.bytes == null).length,
  );
  Future<List<QueryRow>> _members(String session) => database
      .customSelect(
        'SELECT m.platform,m.native_id,m.volume FROM session_item s JOIN media_ref m ON m.id=s.media_id WHERE s.session_id=? ORDER BY s.ordinal',
        variables: [Variable<String>(session)],
      )
      .get();
  static MediaId _id(QueryRow row) => MediaId(
    platform: MediaPlatform.values.byName(row.read<String>('platform')),
    nativeId: row.read<String>('native_id'),
    volume: row.read<String>('volume'),
  );
  @override
  Future<bool> committed(String operationId, List<MediaId> media) async {
    final match = RegExp(
      r'^(t1:[0-9a-f]{32})\.b[0-9a-f]{8}$',
    ).firstMatch(operationId);
    if (match == null ||
        media.isEmpty ||
        media.length > 100 ||
        media.any((id) => !contains(id))) {
      return false;
    }
    final child = await (database.select(
      database.trashOperations,
    )..where((t) => t.id.equals(operationId))).getSingleOrNull();
    final parent = await (database.select(
      database.trashOperations,
    )..where((t) => t.id.equals(match.group(1)!))).getSingleOrNull();
    if (child?.state != 'REQUESTED' ||
        parent?.state != 'REQUESTED' ||
        child?.sessionId != parent?.sessionId ||
        !Eng21Scenario.values.any((s) => s.sessionId == child?.sessionId)) {
      return false;
    }
    final session = await (database.select(
      database.cleaningSessions,
    )..where((t) => t.id.equals(child!.sessionId))).getSingleOrNull();
    if (session?.status != 'executing') return false;
    final rows = await database
        .customSelect(
          'SELECT m.platform,m.native_id,m.volume FROM trash_item i JOIN media_ref m ON m.id=i.media_id '
          'JOIN session_item s ON s.media_id=m.id AND s.session_id=? WHERE i.operation_id=? ORDER BY s.ordinal',
          variables: [
            Variable<String>(child!.sessionId),
            Variable<String>(operationId),
          ],
        )
        .get();
    return rows.length == media.length &&
        List.generate(
          rows.length,
          (i) => _id(rows[i]) == media[i],
        ).every((v) => v);
  }

  @override
  Future<Eng21FixtureProgress> inspect() async {
    final operations = await database.select(database.trashOperations).get();
    final sessions = await database.select(database.cleaningSessions).get();
    if (sessions.any(
      (r) => !Eng21Scenario.values.any((s) => s.sessionId == r.id),
    )) {
      throw StateError('Unexpected acceptance state');
    }
    var pending = operations.any((r) => r.finishedAt == null);
    final reports = <Eng21Scenario, TrashExecutionReport>{};
    for (final scenario in Eng21Scenario.values) {
      final roots = operations
          .where(
            (r) => r.sessionId == scenario.sessionId && !r.id.contains('.b'),
          )
          .toList();
      if (roots.isEmpty) continue;
      if (roots.length != 1) throw StateError('Unexpected acceptance state');
      final rows = await database
          .customSelect(
            'SELECT o.state,i.status,COUNT(*) AS n FROM trash_operation o JOIN trash_item i ON i.operation_id=o.id '
            'WHERE o.session_id=? GROUP BY o.state,i.status',
            variables: [Variable<String>(scenario.sessionId)],
          )
          .get();
      var success = 0, cancelled = 0, failed = 0, unknown = 0, notRequested = 0;
      for (final row in rows) {
        final n = row.read<int>('n');
        final state = row.read<String>('state');
        final status = row.read<String>('status');
        if (state == 'STAGED' || state == 'NOT_REQUESTED') {
          notRequested += n;
        } else {
          switch (status) {
            case 'success':
              success += n;
            case 'cancelled':
              cancelled += n;
            case 'failed':
              failed += n;
            default:
              unknown += n;
          }
        }
      }
      if (success + cancelled + failed + unknown + notRequested !=
          scenario.count) {
        pending = true;
        continue;
      }
      reports[scenario] = TrashExecutionReport(
        operationId: roots.single.id,
        status: unknown > 0
            ? TrashExecutionStatus.recoveryRequired
            : cancelled + failed + notRequested == 0
            ? TrashExecutionStatus.completed
            : TrashExecutionStatus.partial,
        success: success,
        cancelled: cancelled,
        failed: failed,
        unknown: unknown,
        notRequested: notRequested,
      );
    }
    return Eng21FixtureProgress(
      reports: reports,
      pending: pending,
      operations: operations.length,
    );
  }
}
