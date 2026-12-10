import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';

const _epochMilliseconds = 1796860800123;
const _sessionOne = 'fixture-session-1';
const _sessionTwo = 'fixture-session-2';
const _mediaOne = 'fixture-media-1';
const _mediaTwo = 'fixture-media-2';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
  });

  test('event IDs and per-session sequence numbers are unique', () async {
    await _seedSessionItem(database);
    await _insertEvent(database, 'fixture-event-1', sequence: 1);

    await expectLater(
      _insertEvent(database, 'fixture-event-1', sequence: 2),
      _uniqueFailure,
    );
    await expectLater(
      _insertEvent(database, 'fixture-event-2', sequence: 1),
      _uniqueFailure,
    );
    expect(await _count(database, 'decision_event'), 1);

    await _insertSession(database, _sessionTwo);
    await _insertSessionItem(database, sessionId: _sessionTwo);
    await _insertEvent(
      database,
      'fixture-event-2',
      sessionId: _sessionTwo,
      sequence: 1,
    );
    expect(await _count(database, 'decision_event'), 2);
  });

  test(
    'session items have unique media and ordinals within a session',
    () async {
      await _seedSessionItem(database);
      await _insertMedia(database, _mediaTwo, nativeId: '900002');

      await expectLater(
        _insertSessionItem(database, ordinal: 1),
        _uniqueFailure,
      );
      await expectLater(
        _insertSessionItem(database, mediaId: _mediaTwo),
        _uniqueFailure,
      );
      expect(await _count(database, 'session_item'), 1);

      await _insertSession(database, _sessionTwo);
      await _insertSessionItem(database, sessionId: _sessionTwo);
      expect(await _count(database, 'session_item'), 2);
    },
  );

  test('media identity includes platform, native ID and volume', () async {
    await _insertMedia(database, _mediaOne);
    await expectLater(
      _insertMedia(database, 'fixture-media-duplicate'),
      _uniqueFailure,
    );

    await _insertMedia(
      database,
      'fixture-media-other-volume',
      volume: 'external_primary',
    );
    await _insertMedia(
      database,
      'fixture-media-other-platform',
      platform: 'ios',
    );
    expect(await _count(database, 'media_ref'), 3);
  });

  test(
    'failed transaction rolls back event, decision and cursor revision',
    () async {
      await _seedSessionItem(database);

      await expectLater(
        database.transaction(() async {
          await _insertEvent(database, 'fixture-event-rollback', sequence: 1);
          await _recordDecisionAndCursor(database);
          // Fail after every related write, rather than before the updates.
          await _insertEvent(database, 'fixture-event-rollback', sequence: 2);
        }),
        _uniqueFailure,
      );

      expect(await _count(database, 'decision_event'), 0);
      final item = await database
          .customSelect('SELECT decision FROM session_item')
          .getSingle();
      expect(item.readNullable<String>('decision'), isNull);
      final session = await database
          .customSelect(
            'SELECT cursor, revision, updated_at FROM cleaning_session',
          )
          .getSingle();
      expect(session.read<int>('cursor'), 0);
      expect(session.read<int>('revision'), 0);
      expect(session.read<int>('updated_at'), _epochMilliseconds);

      await database.transaction(() async {
        await _insertEvent(database, 'fixture-event-rollback', sequence: 1);
        await _recordDecisionAndCursor(database);
      });
      expect(await _count(database, 'decision_event'), 1);
      final committed = await database
          .customSelect(
            'SELECT item.decision, session.cursor, session.revision '
            'FROM session_item AS item '
            'JOIN cleaning_session AS session ON session.id = item.session_id',
          )
          .getSingle();
      expect(committed.read<String>('decision'), 'candidate');
      expect(committed.read<int>('cursor'), 1);
      expect(committed.read<int>('revision'), 1);
    },
  );

  test('foreign keys reject orphan items, events and trash records', () async {
    await _seedSessionItem(database);
    await _insertMedia(database, _mediaTwo, nativeId: '900002');

    await expectLater(
      _insertSessionItem(database, sessionId: 'fixture-missing-session'),
      _foreignKeyFailure,
    );
    await expectLater(
      _insertSessionItem(
        database,
        mediaId: 'fixture-missing-media',
        ordinal: 1,
      ),
      _foreignKeyFailure,
    );
    await expectLater(
      _insertEvent(
        database,
        'fixture-orphan-session-event',
        sessionId: 'fixture-missing-session',
        sequence: 1,
      ),
      _foreignKeyFailure,
    );
    // Both parents exist, but this media is not an item of this session.
    await expectLater(
      _insertEvent(
        database,
        'fixture-orphan-item-event',
        mediaId: _mediaTwo,
        sequence: 1,
      ),
      _foreignKeyFailure,
    );
    await expectLater(
      _insertOperation(
        database,
        'fixture-orphan-operation',
        sessionId: 'fixture-missing-session',
      ),
      _foreignKeyFailure,
    );
    await expectLater(
      _insertTrashItem(database, operationId: 'fixture-missing-operation'),
      _foreignKeyFailure,
    );
    await _insertOperation(database, 'fixture-operation-1');
    await expectLater(
      _insertTrashItem(database, mediaId: 'fixture-missing-media'),
      _foreignKeyFailure,
    );

    expect(await _count(database, 'session_item'), 1);
    expect(await _count(database, 'decision_event'), 0);
    expect(await _count(database, 'trash_operation'), 1);
    expect(await _count(database, 'trash_item'), 0);
  });

  test(
    'restricted deletes preserve referenced cleaning and trash history',
    () async {
      await _seedSessionItem(database);
      await _insertEvent(database, 'fixture-event-1', sequence: 1);
      await _insertOperation(database, 'fixture-operation-1');
      await _insertTrashItem(database);

      await expectLater(
        database.customStatement('DELETE FROM media_ref WHERE id = ?', [
          _mediaOne,
        ]),
        _foreignKeyFailure,
      );
      await expectLater(
        database.customStatement('DELETE FROM cleaning_session WHERE id = ?', [
          _sessionOne,
        ]),
        _foreignKeyFailure,
      );
      await expectLater(
        database.customStatement(
          'DELETE FROM session_item WHERE session_id = ? AND media_id = ?',
          [_sessionOne, _mediaOne],
        ),
        _foreignKeyFailure,
      );
      await expectLater(
        database.customStatement('DELETE FROM trash_operation WHERE id = ?', [
          'fixture-operation-1',
        ]),
        _foreignKeyFailure,
      );

      for (final table in [
        'media_ref',
        'cleaning_session',
        'session_item',
        'decision_event',
        'trash_operation',
        'trash_item',
      ]) {
        expect(await _count(database, table), 1, reason: '$table must survive');
      }
    },
  );

  test('trash item identity is the operation and media pair', () async {
    await _seedSessionItem(database);
    await _insertMedia(database, _mediaTwo, nativeId: '900002');
    await _insertOperation(database, 'fixture-operation-1');
    await _insertOperation(database, 'fixture-operation-2', state: 'unknown');
    await _insertTrashItem(database);

    await expectLater(_insertTrashItem(database), _uniqueFailure);
    await _insertTrashItem(database, operationId: 'fixture-operation-2');
    await _insertTrashItem(database, mediaId: _mediaTwo);
    expect(await _count(database, 'trash_item'), 3);
  });

  test(
    'undo targets must exist, differ from self and retain their history',
    () async {
      await _seedSessionItem(database);
      await _insertEvent(database, 'fixture-event-1', sequence: 1);

      await expectLater(
        _insertEvent(
          database,
          'fixture-missing-target-event',
          sequence: 2,
          previousDecision: 'candidate',
          newDecision: 'keep',
          undoTarget: 'fixture-missing-target',
        ),
        _foreignKeyFailure,
      );
      await expectLater(
        _insertEvent(
          database,
          'fixture-self-target-event',
          sequence: 2,
          previousDecision: 'candidate',
          newDecision: 'keep',
          undoTarget: 'fixture-self-target-event',
        ),
        throwsA(
          isA<SqliteException>().having(
            (error) => error.extendedResultCode,
            'SQLite CHECK constraint result code',
            275,
          ),
        ),
      );
      expect(await _count(database, 'decision_event'), 1);

      await _insertEvent(
        database,
        'fixture-undo-event',
        sequence: 2,
        previousDecision: 'candidate',
        newDecision: 'keep',
        undoTarget: 'fixture-event-1',
      );
      await expectLater(
        database.customStatement(
          'DELETE FROM decision_event WHERE event_id = ?',
          ['fixture-event-1'],
        ),
        _foreignKeyFailure,
      );
      expect(await _count(database, 'decision_event'), 2);
    },
  );
}

Future<void> _insertMedia(
  AppDatabase database,
  String id, {
  String nativeId = '900001',
  String platform = 'android',
  String volume = 'external',
}) => database.customStatement(
  'INSERT INTO media_ref (id, platform, native_id, volume, last_seen_at) '
  'VALUES (?, ?, ?, ?, ?)',
  [id, platform, nativeId, volume, _epochMilliseconds],
);

Future<void> _insertSession(AppDatabase database, String id) =>
    database.customStatement(
      'INSERT INTO cleaning_session '
      '(id, status, filter_json, created_at, updated_at, cursor, revision) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      [id, 'active', '{}', _epochMilliseconds, _epochMilliseconds, 0, 0],
    );

Future<void> _insertSessionItem(
  AppDatabase database, {
  String sessionId = _sessionOne,
  String mediaId = _mediaOne,
  int ordinal = 0,
}) => database.customStatement(
  'INSERT INTO session_item (session_id, media_id, ordinal, decision) '
  'VALUES (?, ?, ?, ?)',
  [sessionId, mediaId, ordinal, null],
);

Future<void> _seedSessionItem(AppDatabase database) async {
  await _insertMedia(database, _mediaOne);
  await _insertSession(database, _sessionOne);
  await _insertSessionItem(database);
}

Future<void> _insertEvent(
  AppDatabase database,
  String eventId, {
  String sessionId = _sessionOne,
  String mediaId = _mediaOne,
  required int sequence,
  String? previousDecision,
  String newDecision = 'candidate',
  String? undoTarget,
}) => database.customStatement(
  'INSERT INTO decision_event '
  '(event_id, session_id, media_id, previous_decision, new_decision, '
  'sequence, created_at, undo_target) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
  [
    eventId,
    sessionId,
    mediaId,
    previousDecision,
    newDecision,
    sequence,
    _epochMilliseconds,
    undoTarget,
  ],
);

Future<void> _recordDecisionAndCursor(AppDatabase database) async {
  await database.customStatement(
    'UPDATE session_item SET decision = ? WHERE session_id = ? AND media_id = ?',
    ['candidate', _sessionOne, _mediaOne],
  );
  await database.customStatement(
    'UPDATE cleaning_session SET cursor = ?, revision = ?, updated_at = ? '
    'WHERE id = ?',
    [1, 1, _epochMilliseconds + 1000, _sessionOne],
  );
}

Future<void> _insertOperation(
  AppDatabase database,
  String id, {
  String sessionId = _sessionOne,
  String state = 'requested',
}) => database.customStatement(
  'INSERT INTO trash_operation (id, session_id, state, requested_at) '
  'VALUES (?, ?, ?, ?)',
  [id, sessionId, state, _epochMilliseconds],
);

Future<void> _insertTrashItem(
  AppDatabase database, {
  String operationId = 'fixture-operation-1',
  String mediaId = _mediaOne,
}) => database.customStatement(
  'INSERT INTO trash_item (operation_id, media_id, status) VALUES (?, ?, ?)',
  [operationId, mediaId, 'unknown'],
);

Future<int> _count(AppDatabase database, String table) async {
  final row = await database
      .customSelect('SELECT COUNT(*) AS count FROM $table')
      .getSingle();
  return row.read<int>('count');
}

Matcher get _uniqueFailure => throwsA(
  isA<SqliteException>()
      .having((error) => error.resultCode, 'SQLite constraint result code', 19)
      .having(
        (error) => error.extendedResultCode,
        'SQLite PRIMARY KEY or UNIQUE constraint result code',
        anyOf(1555, 2067),
      ),
);

Matcher get _foreignKeyFailure => throwsA(
  isA<SqliteException>()
      .having((error) => error.resultCode, 'SQLite constraint result code', 19)
      .having(
        (error) => error.extendedResultCode,
        'SQLite FOREIGN KEY or RESTRICT constraint result code',
        anyOf(787, 1811),
      ),
);
