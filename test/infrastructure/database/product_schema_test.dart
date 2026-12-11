import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';

void main() {
  late AppDatabase database;
  final instant = DateTime.utc(2026, 12, 10, 8, 9, 10, 987);

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
  });

  test(
    'fresh product v1 contains exactly the seven canonical tables',
    () async {
      final tables = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' "
            "AND name NOT LIKE 'sqlite_%' ORDER BY name",
          )
          .get();
      expect(tables.map((row) => row.read<String>('name')), [
        'cleaning_session',
        'decision_event',
        'media_ref',
        'session_item',
        'settings',
        'trash_item',
        'trash_operation',
      ]);
      expect(database.allTables.length, 7);
      expect(
        (await database.customSelect('PRAGMA user_version').getSingle())
            .read<int>('user_version'),
        1,
      );
      expect(
        (await database.customSelect('PRAGMA foreign_keys').getSingle())
            .read<int>('foreign_keys'),
        1,
      );
    },
  );

  test('explicit null volume normalizes before identity uniqueness', () async {
    await database
        .into(database.mediaRefs)
        .insert(
          MediaRefsCompanion.insert(
            id: 'fixture-media',
            platform: 'android',
            nativeId: 'fixture-native',
            lastSeenAt: instant,
            volume: const Value(null),
          ),
        );
    final row = await database.select(database.mediaRefs).getSingle();
    expect(row.volume, '');
    expect(
      (await database.customSelect('SELECT volume FROM media_ref').getSingle())
          .read<String>('volume'),
      '',
    );
    await expectLater(
      database
          .into(database.mediaRefs)
          .insert(
            MediaRefsCompanion.insert(
              id: 'fixture-duplicate',
              platform: 'android',
              nativeId: 'fixture-native',
              lastSeenAt: instant,
              // Omitted volume must have the same identity as explicit Dart null.
            ),
          ),
      throwsA(
        isA<SqliteException>().having(
          (error) => error.extendedResultCode,
          'unique code',
          2067,
        ),
      ),
    );
    await expectLater(
      database.customStatement(
        'INSERT INTO media_ref (id,platform,native_id,volume,last_seen_at) '
        'VALUES (?, ?, ?, NULL, ?)',
        [
          'fixture-raw-null',
          'android',
          'fixture-other',
          instant.millisecondsSinceEpoch,
        ],
      ),
      throwsA(
        isA<SqliteException>().having(
          (error) => error.extendedResultCode,
          'not-null code',
          1299,
        ),
      ),
    );
  });

  test(
    'unknown metadata stays null and timestamp roundtrip preserves UTC ms',
    () async {
      await database
          .into(database.mediaRefs)
          .insert(
            MediaRefsCompanion.insert(
              id: 'fixture-media',
              platform: 'android',
              nativeId: 'fixture-native',
              capturedAt: Value(instant.toLocal()),
              lastSeenAt: instant.toLocal(),
            ),
          );
      final row = await database.select(database.mediaRefs).getSingle();
      expect(row.capturedAt, instant);
      expect(row.capturedAt!.isUtc, isTrue);
      expect(row.lastSeenAt, instant);
      expect(row.lastSeenAt.isUtc, isTrue);
      expect([
        row.width,
        row.height,
        row.bytes,
        row.favorite,
      ], everyElement(isNull));
      final raw = await database
          .customSelect('SELECT captured_at, last_seen_at FROM media_ref')
          .getSingle();
      expect(raw.read<int>('captured_at'), instant.millisecondsSinceEpoch);
      expect(raw.read<int>('last_seen_at'), instant.millisecondsSinceEpoch);

      await database
          .into(database.mediaRefs)
          .insert(
            MediaRefsCompanion.insert(
              id: 'fixture-unknown-capture',
              platform: 'ios',
              nativeId: 'fixture-other',
              lastSeenAt: instant,
              favorite: const Value(false),
              bytes: const Value(0),
            ),
          );
      final unknown =
          await (database.select(database.mediaRefs)
                ..where((table) => table.id.equals('fixture-unknown-capture')))
              .getSingle();
      expect(unknown.capturedAt, isNull);
      expect(unknown.favorite, isFalse);
      expect(unknown.bytes, 0);
    },
  );

  test(
    'every persisted timestamp is returned as an exact UTC instant',
    () async {
      await database
          .into(database.mediaRefs)
          .insert(
            MediaRefsCompanion.insert(
              id: 'fixture-media',
              platform: 'android',
              nativeId: 'fixture-native',
              lastSeenAt: instant,
            ),
          );
      await database
          .into(database.cleaningSessions)
          .insert(
            CleaningSessionsCompanion.insert(
              id: 'fixture-session',
              status: 'active',
              filterJson: '{}',
              createdAt: instant.toLocal(),
              updatedAt: instant.toLocal(),
            ),
          );
      await database
          .into(database.sessionItems)
          .insert(
            SessionItemsCompanion.insert(
              sessionId: 'fixture-session',
              mediaId: 'fixture-media',
              ordinal: 0,
            ),
          );
      await database
          .into(database.decisionEvents)
          .insert(
            DecisionEventsCompanion.insert(
              eventId: 'fixture-event',
              sessionId: 'fixture-session',
              mediaId: 'fixture-media',
              sequence: 0,
              createdAt: instant.toLocal(),
              newDecision: const Value('candidate'),
            ),
          );
      await database
          .into(database.trashOperations)
          .insert(
            TrashOperationsCompanion.insert(
              id: 'fixture-operation',
              sessionId: 'fixture-session',
              state: 'REQUESTED',
              requestedAt: instant.toLocal(),
              finishedAt: Value(instant.toLocal()),
            ),
          );
      await database
          .into(database.trashItems)
          .insert(
            TrashItemsCompanion.insert(
              operationId: 'fixture-operation',
              mediaId: 'fixture-media',
              status: 'unknown',
              verifiedAt: Value(instant.toLocal()),
            ),
          );
      final session = await database
          .select(database.cleaningSessions)
          .getSingle();
      final event = await database.select(database.decisionEvents).getSingle();
      final operation = await database
          .select(database.trashOperations)
          .getSingle();
      final item = await database.select(database.trashItems).getSingle();
      for (final value in [
        session.createdAt,
        session.updatedAt,
        event.createdAt,
        operation.requestedAt,
        operation.finishedAt!,
        item.verifiedAt!,
      ]) {
        expect(value, instant);
        expect(value.isUtc, isTrue);
      }
    },
  );

  test('session vocabulary matches domain and rejects unknown status', () async {
    for (final status in CleaningSessionStatus.values) {
      await database
          .into(database.cleaningSessions)
          .insert(
            CleaningSessionsCompanion.insert(
              id: 'fixture-${status.name}',
              status: status.name,
              filterJson: '{}',
              createdAt: instant,
              updatedAt: instant,
            ),
          );
    }
    await expectLater(
      database.customStatement(
        'INSERT INTO cleaning_session (id,status,filter_json,created_at,updated_at) '
        'VALUES (?, ?, ?, ?, ?)',
        ['fixture-invalid', 'invalid', '{}', 1, 1],
      ),
      _checkFailure,
    );
    expect(
      (await database.select(database.cleaningSessions).get()).length,
      CleaningSessionStatus.values.length,
    );
  });

  test(
    'negative cursors revisions and ordinals are rejected without writes',
    () async {
      await database.customStatement(
        "INSERT INTO cleaning_session(id,status,filter_json,created_at,updated_at) "
        "VALUES ('fixture-session','active','{}',1,1)",
      );
      for (final statement in [
        "UPDATE cleaning_session SET cursor=-1 WHERE id='fixture-session'",
        "UPDATE cleaning_session SET revision=-1 WHERE id='fixture-session'",
      ]) {
        await expectLater(database.customStatement(statement), _checkFailure);
      }
      await database
          .into(database.mediaRefs)
          .insert(
            MediaRefsCompanion.insert(
              id: 'fixture-media',
              platform: 'android',
              nativeId: 'fixture-native',
              lastSeenAt: instant,
            ),
          );
      await expectLater(
        database.customStatement(
          "INSERT INTO session_item(session_id,media_id,ordinal) "
          "VALUES ('fixture-session','fixture-media',-1)",
        ),
        _checkFailure,
      );
      final session = await database
          .select(database.cleaningSessions)
          .getSingle();
      expect(session.cursor, isNull);
      expect(session.revision, 0);
      expect(await database.select(database.sessionItems).get(), isEmpty);
    },
  );

  test('required read indexes and unique ordering indexes are present', () async {
    final indexes = await database
        .customSelect("SELECT name FROM sqlite_master WHERE type='index'")
        .get();
    expect(
      indexes.map((row) => row.read<String>('name')),
      containsAll([
        'media_ref_captured_at',
        'cleaning_session_status',
        'trash_operation_state',
        'trash_operation_session_state',
      ]),
    );
    for (final table in ['session_item', 'decision_event']) {
      final query = table == 'session_item'
          ? "SELECT * FROM session_item WHERE session_id='fixture' ORDER BY ordinal"
          : "SELECT * FROM decision_event WHERE session_id='fixture' ORDER BY sequence";
      final plan = await database
          .customSelect('EXPLAIN QUERY PLAN $query')
          .get();
      expect(
        plan.map((row) => row.read<String>('detail')).join(),
        contains('USING INDEX'),
      );
      expect(
        plan.map((row) => row.read<String>('detail')).join(),
        isNot(contains('TEMP B-TREE')),
      );
    }
  });
}

Matcher get _checkFailure => throwsA(
  isA<SqliteException>().having(
    (error) => error.extendedResultCode,
    'check code',
    275,
  ),
);
