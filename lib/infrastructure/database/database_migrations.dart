import 'package:drift/drift.dart';

MigrationStrategy guardedMigrations(GeneratedDatabase database) =>
    MigrationStrategy(
      onUpgrade: (_, _, _) async {
        // A schema mismatch never authorizes deleting or recreating user data.
        throw StateError('Database schema migration required');
      },
      beforeOpen: (_) async {
        await database.customStatement('PRAGMA foreign_keys = ON');
        final row = await database
            .customSelect('PRAGMA foreign_keys')
            .getSingle();
        if (row.read<int>('foreign_keys') != 1) {
          throw StateError('Database foreign keys unavailable');
        }
      },
    );
