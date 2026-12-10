import 'dart:io';

import 'package:drift/drift.dart' show GeneratedDatabase;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'package:gallery_cleaner/infrastructure/database/bootstrap_database.dart';
import 'package:gallery_cleaner/infrastructure/database/database_connection.dart';

import 'schema/schema.dart';

const _epochMilliseconds = 1796860800123;
const _strictValidation = ValidationOptions(validateDropped: true);
const _productTableNames = {
  'media_ref',
  'cleaning_session',
  'session_item',
  'decision_event',
  'trash_operation',
  'trash_item',
  'settings',
};

void main() {
  test('fresh product schema matches the frozen v1 snapshot', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final verifier = SchemaVerifier(GeneratedHelper());

    await verifier.migrateAndValidate(database, 1, options: _strictValidation);

    expect(database.schemaVersion, 1);
    expect(await _userVersion(database), 1);
  });

  test(
    'frozen v1 baseline validation preserves fixtures and foreign keys',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final connection = await verifier.startAt(1);
      final database = AppDatabase(connection);
      addTearDown(database.close);
      await database.customStatement(
        'INSERT INTO settings (key, value) VALUES (?, ?)',
        ['fixture-setting', 'frozen-v1-value'],
      );
      await database.customStatement(
        'INSERT INTO media_ref '
        '(id, platform, native_id, captured_at, last_seen_at) '
        'VALUES (?, ?, ?, ?, ?)',
        [
          'fixture-media',
          'android',
          'fixture-native-reference',
          _epochMilliseconds,
          _epochMilliseconds,
        ],
      );

      // This checks the existing v1 baseline; it is not a version upgrade.
      await verifier.migrateAndValidate(
        database,
        1,
        options: _strictValidation,
      );

      final setting = await database
          .customSelect(
            "SELECT value FROM settings WHERE key = 'fixture-setting'",
          )
          .getSingle();
      expect(setting.read<String>('value'), 'frozen-v1-value');
      final media = await database
          .customSelect(
            "SELECT native_id, volume, captured_at, last_seen_at FROM media_ref "
            "WHERE id = 'fixture-media'",
          )
          .getSingle();
      expect(media.read<String>('native_id'), 'fixture-native-reference');
      expect(media.read<String>('volume'), '');
      expect(media.read<int>('captured_at'), _epochMilliseconds);
      expect(media.read<int>('last_seen_at'), _epochMilliseconds);
      expect(await _userVersion(database), 1);
      final foreignKeys = await database
          .customSelect('PRAGMA foreign_keys')
          .getSingle();
      expect(foreignKeys.read<int>('foreign_keys'), 1);
      await expectLater(
        database.customStatement(
          'INSERT INTO session_item (session_id, media_id, ordinal) '
          'VALUES (?, ?, ?)',
          ['fixture-missing-session', 'fixture-media', 0],
        ),
        throwsA(
          isA<SqliteException>().having(
            (error) => error.extendedResultCode,
            'SQLite foreign key constraint result code',
            787,
          ),
        ),
      );
      expect(
        await database.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    },
  );

  test('frozen v1 verification detects an unexpected schema column', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final verifier = SchemaVerifier(GeneratedHelper());
    await database.customStatement(
      'ALTER TABLE settings ADD COLUMN unexpected TEXT',
    );

    await expectLater(
      verifier.migrateAndValidate(database, 1, options: _strictValidation),
      throwsA(isA<SchemaMismatch>()),
    );
  });

  test(
    'unsupported product version preserves its setting and user_version',
    () async {
      final fixtures = await _TemporaryDatabaseFiles.create([appDatabaseName]);
      final file = fixtures.database(appDatabaseName);
      AppDatabase? openedDatabase;
      addTearDown(() async {
        await openedDatabase?.close();
        await fixtures.delete();
      });

      final versionTwo = _VersionTwoProductDatabase(NativeDatabase(file));
      openedDatabase = versionTwo;
      await versionTwo.customStatement(
        'INSERT INTO settings (key, value) VALUES (?, ?)',
        ['fixture-future-setting', 'preserved-version-two-value'],
      );
      expect(await _userVersion(versionTwo), 2);
      await versionTwo.close();
      openedDatabase = null;

      final incompatible = AppDatabase(NativeDatabase(file));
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
      final recovered = _VersionTwoProductDatabase(NativeDatabase(file));
      openedDatabase = recovered;
      expect(await _userVersion(recovered), 2);
      final setting = await recovered
          .customSelect(
            "SELECT value FROM settings WHERE key = 'fixture-future-setting'",
          )
          .getSingle();
      expect(setting.read<String>('value'), 'preserved-version-two-value');
    },
  );

  test(
    'product v1 file creation preserves the separate bootstrap fixture',
    () async {
      final fixtures = await _TemporaryDatabaseFiles.create([
        bootstrapDatabaseName,
        appDatabaseName,
      ]);
      final bootstrapFile = fixtures.database(bootstrapDatabaseName);
      final productFile = fixtures.database(appDatabaseName);
      GeneratedDatabase? openedDatabase;
      addTearDown(() async {
        await openedDatabase?.close();
        await fixtures.delete();
      });
      expect(bootstrapFile.path, isNot(productFile.path));

      final bootstrap = BootstrapDatabase(NativeDatabase(bootstrapFile));
      openedDatabase = bootstrap;
      await bootstrap.customStatement(
        'CREATE TABLE eng12_device_fixture '
        '(id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
      );
      await bootstrap.customStatement(
        'INSERT INTO eng12_device_fixture (id, value) VALUES (?, ?)',
        [1, 'preserved-bootstrap-fixture'],
      );
      final originalTables = await _tableDefinitions(bootstrap);
      expect(await _userVersion(bootstrap), 1);
      await bootstrap.close();
      openedDatabase = null;

      final product = AppDatabase(NativeDatabase(productFile));
      openedDatabase = product;
      final productTables = await _tableDefinitions(product);
      expect(
        productTables.map((table) => table['name']),
        unorderedEquals(_productTableNames),
      );
      expect(await _userVersion(product), 1);
      await product.customStatement(
        'INSERT INTO settings (key, value) VALUES (?, ?)',
        ['fixture-product-setting', 'independent-product-value'],
      );
      await product.close();
      openedDatabase = null;

      expect(await bootstrapFile.exists(), isTrue);
      expect(await productFile.exists(), isTrue);
      final reopenedBootstrap = BootstrapDatabase(
        NativeDatabase(bootstrapFile),
      );
      openedDatabase = reopenedBootstrap;
      expect(await _tableDefinitions(reopenedBootstrap), originalTables);
      expect(await _userVersion(reopenedBootstrap), 1);
      final fixture = await reopenedBootstrap
          .customSelect('SELECT value FROM eng12_device_fixture WHERE id = 1')
          .getSingle();
      expect(fixture.read<String>('value'), 'preserved-bootstrap-fixture');
    },
  );
}

class _VersionTwoProductDatabase extends AppDatabase {
  _VersionTwoProductDatabase(super.executor);

  @override
  int get schemaVersion => 2;
}

Future<int> _userVersion(GeneratedDatabase database) async {
  final row = await database.customSelect('PRAGMA user_version').getSingle();
  return row.read<int>('user_version');
}

Future<List<Map<String, Object?>>> _tableDefinitions(
  GeneratedDatabase database,
) async {
  final rows = await database
      .customSelect(
        "SELECT name, sql FROM sqlite_master "
        "WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
      )
      .get();
  return rows.map((row) => row.data).toList();
}

class _TemporaryDatabaseFiles {
  _TemporaryDatabaseFiles(this.directory, this.files);

  final Directory directory;
  final Map<String, File> files;

  static Future<_TemporaryDatabaseFiles> create(List<String> names) async {
    final directory = await Directory.systemTemp.createTemp(
      'gallery_cleaner_eng13_',
    );
    return _TemporaryDatabaseFiles(directory, {
      for (final name in names)
        name: File('${directory.path}${Platform.pathSeparator}$name.sqlite'),
    });
  }

  File database(String name) => files[name]!;

  Future<void> delete() async {
    for (final file in files.values) {
      for (final suffix in ['', '-wal', '-shm', '-journal']) {
        final fixtureFile = File('${file.path}$suffix');
        if (await fixtureFile.exists()) {
          await fixtureFile.delete();
        }
      }
    }
    // Unexpected files make cleanup fail rather than widening the deletion.
    await directory.delete();
  }
}
