import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/infrastructure/database/database_connection.dart';

void main() {
  test(
    'scope opens lazily, shares the connection, and closes its owner',
    () async {
      var opens = 0;
      final container = ProviderContainer(
        overrides: [
          databaseExecutorFactoryProvider.overrideWithValue(() {
            opens++;
            return NativeDatabase.memory();
          }),
        ],
      );
      var disposed = false;
      addTearDown(() {
        if (!disposed) container.dispose();
      });
      expect(opens, 0);
      final database = container.read(appDatabaseProvider);
      expect(identical(container.read(appDatabaseProvider), database), isTrue);
      expect(opens, 1);
      expect(
        (await database.customSelect('SELECT 1 AS value').getSingle())
            .read<int>('value'),
        1,
      );
      container.dispose();
      disposed = true;
      // Verify the owner's disposal, without manually closing before this check.
      await Future<void>.delayed(Duration.zero);
      await expectLater(
        database.customSelect('SELECT 1').get(),
        throwsA(isA<StateError>()),
      );
    },
  );

  test('a new scope receives an independent in-memory connection', () async {
    ProviderContainer scope() => ProviderContainer(
      overrides: [
        databaseExecutorFactoryProvider.overrideWithValue(
          NativeDatabase.memory,
        ),
      ],
    );
    final first = scope();
    final second = scope();
    final a = first.read(appDatabaseProvider);
    final b = second.read(appDatabaseProvider);
    try {
      await a.customStatement('CREATE TEMP TABLE eng12_scope (id INTEGER)');
      final rows = await b
          .customSelect(
            "SELECT name FROM sqlite_temp_master WHERE name = 'eng12_scope'",
          )
          .get();
      expect(rows, isEmpty);
    } finally {
      first.dispose();
      second.dispose();
      await Future<void>.delayed(Duration.zero);
    }
  });

  test(
    'unvalidated host opener fails before creating a persistent DB',
    () => expect(openBootstrapDatabaseConnection, throwsUnsupportedError),
    skip: Platform.isAndroid,
  );
}
