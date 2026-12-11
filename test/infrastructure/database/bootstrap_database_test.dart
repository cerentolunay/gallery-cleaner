import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/infrastructure/database/bootstrap_database.dart';

void main() {
  group('ENG-12 BootstrapDatabase infrastructure', () {
    test('a fresh database contains no product tables', () async {
      final database = BootstrapDatabase(NativeDatabase.memory());
      addTearDown(database.close);

      final tables = await database
          .customSelect(
            "SELECT name FROM sqlite_master "
            "WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
          )
          .get();

      expect(tables, isEmpty);
      expect(database.allTables, isEmpty);
    });

    test(
      'in-memory fixture insert and read preserve synthetic values',
      () async {
        final database = BootstrapDatabase(NativeDatabase.memory());
        addTearDown(database.close);
        await _createFixtureTables(database);

        await database.customStatement(
          'INSERT INTO eng12_parent (id, label) VALUES (?, ?)',
          [7, 'Synthetic parent'],
        );
        await database.customStatement(
          'INSERT INTO eng12_child (id, parent_id) VALUES (?, ?)',
          [11, 7],
        );

        final row = await database
            .customSelect(
              'SELECT child.id, child.parent_id, parent.label '
              'FROM eng12_child AS child '
              'JOIN eng12_parent AS parent ON parent.id = child.parent_id',
            )
            .getSingle();

        expect(row.read<int>('id'), 11);
        expect(row.read<int>('parent_id'), 7);
        expect(row.read<String>('label'), 'Synthetic parent');
      },
    );

    test('foreign keys are enabled before the first query', () async {
      final database = BootstrapDatabase(NativeDatabase.memory());
      addTearDown(database.close);

      await _expectForeignKeysEnabled(database);
    });

    test(
      'an orphan fixture insert is rejected without leaving a row',
      () async {
        final database = BootstrapDatabase(NativeDatabase.memory());
        addTearDown(database.close);
        await _createFixtureTables(database);

        await _expectOrphanRejected(database);

        final parents = await database
            .customSelect('SELECT COUNT(*) AS count FROM eng12_parent')
            .getSingle();
        final children = await database
            .customSelect('SELECT COUNT(*) AS count FROM eng12_child')
            .getSingle();
        expect(parents.read<int>('count'), 0);
        expect(children.read<int>('count'), 0);
      },
    );

    test('each independent connection enforces foreign keys', () async {
      final first = BootstrapDatabase(NativeDatabase.memory());
      final second = BootstrapDatabase(NativeDatabase.memory());
      addTearDown(first.close);
      addTearDown(second.close);

      for (final database in [first, second]) {
        await _expectForeignKeysEnabled(database);
        await _createFixtureTables(database);
        await _expectOrphanRejected(database);
      }

      await first.customStatement(
        'INSERT INTO eng12_parent (id, label) VALUES (?, ?)',
        [99, 'First connection only'],
      );
      final secondParents = await second
          .customSelect('SELECT COUNT(*) AS count FROM eng12_parent')
          .getSingle();
      expect(secondParents.read<int>('count'), 0);
      await _expectOrphanRejected(second);
    });

    test('a query cannot reopen a closed connection', () async {
      final database = BootstrapDatabase(NativeDatabase.memory());
      await database.customSelect('SELECT 1').getSingle();
      await database.close();

      await expectLater(
        database.customSelect('SELECT 1').getSingle(),
        throwsStateError,
      );
    });

    test(
      'a file-backed database preserves fixtures after close and reopen',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'gallery_cleaner_eng12_',
        );
        final file = File(
          '${directory.path}${Platform.pathSeparator}fixture.sqlite',
        );
        BootstrapDatabase? openedDatabase;
        addTearDown(() async {
          await openedDatabase?.close();
          // Only exact fixture files are removed; unexpected files fail cleanup.
          for (final suffix in ['', '-wal', '-shm', '-journal']) {
            final fixtureFile = File('${file.path}$suffix');
            if (await fixtureFile.exists()) {
              await fixtureFile.delete();
            }
          }
          await directory.delete();
        });

        final first = BootstrapDatabase(NativeDatabase(file));
        openedDatabase = first;
        await _createFixtureTables(first, temporary: false);
        await first.customStatement(
          'INSERT INTO eng12_parent (id, label) VALUES (?, ?)',
          [99, 'Persisted synthetic parent'],
        );
        await first.customStatement(
          'INSERT INTO eng12_child (id, parent_id) VALUES (?, ?)',
          [1, 99],
        );
        await first.close();
        openedDatabase = null;

        expect(await file.exists(), isTrue);
        final reopened = BootstrapDatabase(NativeDatabase(file));
        openedDatabase = reopened;
        await _expectForeignKeysEnabled(reopened);

        final row = await reopened
            .customSelect(
              'SELECT child.parent_id, parent.label '
              'FROM eng12_child AS child '
              'JOIN eng12_parent AS parent ON parent.id = child.parent_id',
            )
            .getSingle();
        expect(row.read<int>('parent_id'), 99);
        expect(row.read<String>('label'), 'Persisted synthetic parent');
        await expectLater(
          reopened.customStatement(
            'INSERT INTO eng12_child (id, parent_id) VALUES (?, ?)',
            [2, 404],
          ),
          _foreignKeyFailure,
        );
      },
    );

    test(
      'an unsupported version preserves its fixture and schema version',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'gallery_cleaner_eng12_version_',
        );
        final file = File(
          '${directory.path}${Platform.pathSeparator}fixture.sqlite',
        );
        BootstrapDatabase? openedDatabase;
        addTearDown(() async {
          await openedDatabase?.close();
          for (final suffix in ['', '-wal', '-shm', '-journal']) {
            final fixtureFile = File('${file.path}$suffix');
            if (await fixtureFile.exists()) {
              await fixtureFile.delete();
            }
          }
          await directory.delete();
        });

        final versionTwo = _VersionTwoFixtureDatabase(NativeDatabase(file));
        openedDatabase = versionTwo;
        await _createFixtureTables(versionTwo, temporary: false);
        await versionTwo.customStatement(
          'INSERT INTO eng12_parent (id, label) VALUES (?, ?)',
          [7, 'Version two synthetic parent'],
        );
        await versionTwo.customStatement(
          'INSERT INTO eng12_child (id, parent_id) VALUES (?, ?)',
          [11, 7],
        );
        await versionTwo.close();
        openedDatabase = null;

        final incompatible = BootstrapDatabase(NativeDatabase(file));
        openedDatabase = incompatible;
        await expectLater(
          incompatible.customSelect('SELECT 1').getSingle(),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'Database schema migration required',
            ),
          ),
        );
        await incompatible.close();
        openedDatabase = null;

        expect(await file.exists(), isTrue);
        final recovered = _VersionTwoFixtureDatabase(NativeDatabase(file));
        openedDatabase = recovered;
        final version = await recovered
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(version.read<int>('user_version'), 2);
        final row = await recovered
            .customSelect(
              'SELECT child.id, child.parent_id, parent.label '
              'FROM eng12_child AS child '
              'JOIN eng12_parent AS parent ON parent.id = child.parent_id',
            )
            .getSingle();
        expect(row.read<int>('id'), 11);
        expect(row.read<int>('parent_id'), 7);
        expect(row.read<String>('label'), 'Version two synthetic parent');
      },
    );
  });
}

class _VersionTwoFixtureDatabase extends BootstrapDatabase {
  _VersionTwoFixtureDatabase(super.executor);

  @override
  int get schemaVersion => 2;
}

// All schema below is synthetic test data, outside Drift's product schema.
Future<void> _createFixtureTables(
  BootstrapDatabase database, {
  bool temporary = true,
}) async {
  final temporaryKeyword = temporary ? 'TEMP ' : '';
  await database.customStatement(
    'CREATE ${temporaryKeyword}TABLE eng12_parent ('
    'id INTEGER PRIMARY KEY, label TEXT NOT NULL)',
  );
  await database.customStatement(
    'CREATE ${temporaryKeyword}TABLE eng12_child ('
    'id INTEGER PRIMARY KEY, parent_id INTEGER NOT NULL '
    'REFERENCES eng12_parent(id) ON DELETE RESTRICT)',
  );
}

Future<void> _expectForeignKeysEnabled(BootstrapDatabase database) async {
  final row = await database.customSelect('PRAGMA foreign_keys').getSingle();
  expect(row.read<int>('foreign_keys'), 1);
}

Future<void> _expectOrphanRejected(BootstrapDatabase database) => expectLater(
  database.customStatement(
    'INSERT INTO eng12_child (id, parent_id) VALUES (?, ?)',
    [1, 99],
  ),
  _foreignKeyFailure,
);

Matcher get _foreignKeyFailure => throwsA(
  isA<SqliteException>().having(
    (error) => error.extendedResultCode,
    'SQLite foreign key constraint result code',
    787,
  ),
);
