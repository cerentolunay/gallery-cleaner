import 'package:drift/drift.dart';

import 'database_migrations.dart';

part 'bootstrap_database.g.dart';

/// Historical ENG-12 fixture database; never the product database.
@DriftDatabase(tables: [])
class BootstrapDatabase extends _$BootstrapDatabase {
  BootstrapDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => guardedMigrations(this);
}
