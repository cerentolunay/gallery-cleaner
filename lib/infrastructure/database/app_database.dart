import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// ENG-12 connection bootstrap. Product tables and their v1 belong to ENG-13.
/// The bootstrap file has its own name and must never become the product DB.
@DriftDatabase(tables: [])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (_, _, _) async {
      // A schema mismatch is not permission to delete or recreate user data.
      throw StateError('Database schema migration required');
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      final row = await customSelect('PRAGMA foreign_keys').getSingle();
      if (row.read<int>('foreign_keys') != 1) {
        throw StateError('Database foreign keys unavailable');
      }
    },
  );
}
