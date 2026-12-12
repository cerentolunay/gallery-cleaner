import 'package:drift/drift.dart';

import '../../../core/result.dart';
import '../../../infrastructure/database/app_database.dart';
import '../domain/cleaning_session.dart';
import '../domain/session_results_repository.dart';

final class DriftSessionResultsRepository implements SessionResultsRepository {
  const DriftSessionResultsRepository(this.database);
  final AppDatabase database;
  static final _root = RegExp(r'^t1:[0-9a-f]{32}$');
  static final _child = RegExp(r'^(t1:[0-9a-f]{32})\.b[0-9a-f]{8}$');
  static final _recovering = RegExp(r'^RECOVERING:[0-9a-f]{32}$');
  static const _terminal = [
    'SUCCESS',
    'PARTIAL',
    'CANCELLED',
    'FAILED',
    'NOT_REQUESTED',
  ];
  static const _targets =
      "SELECT id FROM cleaning_session WHERE status IN ('completed','partial')";

  @override
  Future<Result<SessionResult?>> detail(String sessionId) =>
      _read(() => _detail(sessionId));

  @override
  Future<Result<SessionHistoryPage>> history({
    SessionHistoryCursor? after,
    int limit = 20,
  }) => _read(() async {
    if (limit < 1 || limit > 50 || (after != null && after.sessionId.isEmpty)) {
      throw const _ResultsFailure(Failure.invalidCursor);
    }
    final rows = await database
        .customSelect(
          "SELECT id FROM cleaning_session WHERE status IN ('completed','partial','executing','recoveryRequired') "
          '${after == null ? '' : 'AND (updated_at<? OR (updated_at=? AND id<?)) '}'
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
    final items = <SessionResult>[];
    for (final row in rows.take(limit)) {
      items.add((await _detail(row.read<String>('id')))!);
    }
    final last = items.lastOrNull;
    return SessionHistoryPage(
      items: items,
      next: rows.length > limit && last != null
          ? SessionHistoryCursor(
              updatedAt: last.updatedAt,
              sessionId: last.sessionId,
            )
          : null,
    );
  });

  Future<SessionResult?> _detail(String id) async {
    final session = await (database.select(
      database.cleaningSessions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (session == null) return null;
    final decisions = await database
        .customSelect(
          "SELECT COUNT(*) AS total,COALESCE(SUM(decision='keep'),0) AS kept,"
          "COALESCE(SUM(decision='candidate'),0) AS candidates,"
          'COALESCE(SUM(decision IS NULL),0) AS unreviewed '
          'FROM session_item WHERE session_id=?',
          variables: [Variable<String>(id)],
        )
        .getSingle();
    final candidates = decisions.read<int>('candidates');
    final operations = await (database.select(
      database.trashOperations,
    )..where((t) => t.sessionId.equals(id))).get();
    final roots = operations.where((o) => _root.hasMatch(o.id)).toList();
    var unrecognized = operations.isNotEmpty && roots.length != 1;
    final rootIds = roots.map((o) => o.id).toSet();
    for (final parent in roots) {
      final terminal = parent.state == 'SUCCESS' || parent.state == 'PARTIAL';
      if ((parent.finishedAt != null) != terminal ||
          (!terminal &&
              parent.state != 'REQUESTED' &&
              parent.state != 'UNKNOWN' &&
              !_recovering.hasMatch(parent.state))) {
        unrecognized = true;
      }
    }
    final receipts = await database
        .customSelect(
          'SELECT i.media_id,i.status,i.error_code,i.verified_at,o.id AS operation_id,o.state,m.bytes,s.decision '
          'FROM trash_item i JOIN trash_operation o ON o.id=i.operation_id '
          'LEFT JOIN media_ref m ON m.id=i.media_id '
          'LEFT JOIN session_item s ON s.media_id=i.media_id AND s.session_id=o.session_id WHERE o.session_id=?',
          variables: [Variable<String>(id)],
        )
        .get();
    final kinds = <String, _Receipt>{};
    final receiptOperationIds = <String>{};
    for (final receipt in receipts) {
      final operationId = receipt.read<String>('operation_id');
      receiptOperationIds.add(operationId);
      if (_root.hasMatch(operationId)) {
        unrecognized = true;
        continue; // Aggregates have no items and never contribute statistics.
      }
      final mediaId = receipt.read<String>('media_id');
      if (receipt.readNullable<String>('decision') != 'candidate') {
        unrecognized = true;
        continue;
      }
      final state = receipt.read<String>('state');
      final status = receipt.read<String>('status');
      final error = receipt.readNullable<String>('error_code');
      final verified = receipt.readNullable<int>('verified_at');
      final match = _child.firstMatch(operationId);
      final known =
          match != null &&
          rootIds.contains(match.group(1)) &&
          {
            'STAGED',
            'REQUESTED',
            'UNKNOWN',
            'SUCCESS',
            'CANCELLED',
            'FAILED',
            'NOT_REQUESTED',
          }.contains(state);
      var kind = _Kind.unknown;
      if (known &&
          (state == 'STAGED' || state == 'NOT_REQUESTED') &&
          status == 'unknown' &&
          error == null &&
          verified == null) {
        kind = _Kind.notRequested;
      } else if (known &&
          state != 'STAGED' &&
          state != 'NOT_REQUESTED' &&
          state != 'REQUESTED') {
        if (status == 'success' && verified != null && error == null) {
          kind = _Kind.success;
        } else if (status == 'cancelled' && verified != null && error == null) {
          kind = _Kind.cancelled;
        } else if (status == 'failed' && verified == null) {
          kind = _Kind.failed;
        } else if (status != 'unknown' || verified != null) {
          unrecognized = true;
        }
      } else if (!known ||
          status != 'unknown' ||
          error != null ||
          verified != null) {
        unrecognized = true;
      }
      if (kinds.containsKey(mediaId)) {
        kinds[mediaId] = const _Receipt(_Kind.unknown, null);
        unrecognized = true;
      } else {
        kinds[mediaId] = _Receipt(kind, receipt.readNullable<int>('bytes'));
      }
    }
    for (final operation in operations.where((o) => !_root.hasMatch(o.id))) {
      if (!_child.hasMatch(operation.id) ||
          (operation.finishedAt != null) !=
              _terminal.contains(operation.state) ||
          !receiptOperationIds.contains(operation.id)) {
        unrecognized = true;
      }
    }
    if (operations.isNotEmpty && kinds.length != candidates) {
      unrecognized = true;
    }
    var bytes = 0, unknownSizes = 0;
    for (final receipt in kinds.values.where((r) => r.kind == _Kind.success)) {
      if (receipt.bytes == null) {
        unknownSizes++;
      } else {
        bytes += receipt.bytes!;
      }
    }
    int count(_Kind kind) => kinds.values.where((r) => r.kind == kind).length;
    return SessionResult(
      sessionId: id,
      status: CleaningSessionStatus.values.byName(session.status),
      createdAt: session.createdAt,
      updatedAt: session.updatedAt,
      total: decisions.read<int>('total'),
      kept: decisions.read<int>('kept'),
      candidates: candidates,
      unreviewed: decisions.read<int>('unreviewed'),
      success: count(_Kind.success),
      cancelled: count(_Kind.cancelled),
      failed: count(_Kind.failed),
      unknown: count(_Kind.unknown),
      notRequested: count(_Kind.notRequested),
      knownBytes: bytes,
      unknownSizes: unknownSizes,
      hasOperations: operations.isNotEmpty,
      journalUnrecognized: unrecognized,
    );
  }

  @override
  Future<Result<int>> clear() => _read(() async {
    final unresolved = await database
        .customSelect(
          "SELECT 1 FROM trash_operation WHERE finished_at IS NULL OR state NOT IN ('SUCCESS','PARTIAL','CANCELLED','FAILED','NOT_REQUESTED') "
          "UNION ALL SELECT 1 FROM cleaning_session WHERE status IN ('executing','recoveryRequired') LIMIT 1",
        )
        .get();
    if (unresolved.isNotEmpty) throw const _ResultsFailure(Failure.busy);
    final targets = await database.customSelect(_targets).get();
    if (targets.isEmpty) return 0;
    // A terminal marker alone is not proof that its receipts are settled.
    // Preserve inconsistent/legacy history rather than erasing uncertainty.
    for (final row in targets) {
      final summary = await _detail(row.read<String>('id'));
      if (summary == null ||
          summary.journalUnrecognized ||
          summary.unknown > 0) {
        throw const _ResultsFailure(Failure.busy);
      }
    }
    final media = await database
        .customSelect(
          'SELECT DISTINCT media_id FROM session_item WHERE session_id IN ($_targets)',
        )
        .get();
    // Remove referring undo events before their targets. Retained-session
    // references or invalid cycles cause a full rollback rather than data loss.
    while ((await database
            .customSelect(
              'SELECT 1 FROM decision_event WHERE session_id IN ($_targets) LIMIT 1',
            )
            .get())
        .isNotEmpty) {
      final removed = await database.customUpdate(
        'DELETE FROM decision_event WHERE session_id IN ($_targets) AND event_id NOT IN '
        '(SELECT undo_target FROM decision_event WHERE undo_target IS NOT NULL)',
        updates: {database.decisionEvents},
      );
      if (removed == 0) throw const _ResultsFailure(Failure.busy);
    }
    await database.customUpdate(
      'DELETE FROM trash_item WHERE operation_id IN '
      '(SELECT id FROM trash_operation WHERE session_id IN ($_targets))',
      updates: {database.trashItems},
    );
    await database.customUpdate(
      'DELETE FROM trash_operation WHERE session_id IN ($_targets)',
      updates: {database.trashOperations},
    );
    await database.customUpdate(
      'DELETE FROM session_item WHERE session_id IN ($_targets)',
      updates: {database.sessionItems},
    );
    await database.customUpdate(
      "DELETE FROM cleaning_session WHERE status IN ('completed','partial')",
      updates: {database.cleaningSessions},
    );
    for (var offset = 0; offset < media.length; offset += 500) {
      final ids = media
          .skip(offset)
          .take(500)
          .map((r) => r.read<String>('media_id'))
          .toList();
      await database.customUpdate(
        'DELETE FROM media_ref WHERE id IN (${List.filled(ids.length, '?').join(',')}) '
        'AND NOT EXISTS(SELECT 1 FROM session_item WHERE media_id=media_ref.id) '
        'AND NOT EXISTS(SELECT 1 FROM trash_item WHERE media_id=media_ref.id) '
        'AND NOT EXISTS(SELECT 1 FROM decision_event WHERE media_id=media_ref.id)',
        variables: ids.map(Variable<String>.new).toList(),
        updates: {database.mediaRefs},
      );
    }
    return targets.length;
  });

  Future<Result<T>> _read<T>(Future<T> Function() action) async {
    try {
      return Success(await database.transaction(action));
    } on _ResultsFailure catch (error) {
      return Failed(error.failure);
    } catch (_) {
      return const Failed(Failure.storageUnavailable);
    }
  }
}

enum _Kind { success, cancelled, failed, unknown, notRequested }

final class _Receipt {
  const _Receipt(this.kind, this.bytes);
  final _Kind kind;
  final int? bytes;
}

final class _ResultsFailure implements Exception {
  const _ResultsFailure(this.failure);
  final Failure failure;
}
