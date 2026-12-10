import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gallery_cleaner/infrastructure/database/bootstrap_database.dart';
import 'package:gallery_cleaner/infrastructure/database/database_connection.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android private bootstrap database opens and preserves fixture',
    (tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        final database = BootstrapDatabase(openBootstrapDatabaseConnection());
        try {
          expect(
            (await database.customSelect('PRAGMA foreign_keys').getSingle())
                .read<int>('foreign_keys'),
            1,
          );
          await database.customStatement(
            'CREATE TABLE IF NOT EXISTS eng12_device_fixture '
            '(id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
          );
          await database.customStatement(
            'INSERT OR REPLACE INTO eng12_device_fixture (id, value) VALUES (?, ?)',
            [1, 'synthetic-fixture'],
          );
        } finally {
          await database.close();
        }
        final reopened = BootstrapDatabase(openBootstrapDatabaseConnection());
        try {
          final row = await reopened
              .customSelect(
                'SELECT value FROM eng12_device_fixture WHERE id = 1',
              )
              .getSingle();
          expect(row.read<String>('value'), 'synthetic-fixture');
          expect(
            (await reopened.customSelect('PRAGMA foreign_keys').getSingle())
                .read<int>('foreign_keys'),
            1,
          );
        } finally {
          await reopened.close();
        }
      });
    },
    skip: !Platform.isAndroid,
  );
}
