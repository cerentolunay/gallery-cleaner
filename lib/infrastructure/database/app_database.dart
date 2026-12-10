import 'package:drift/drift.dart';

import 'database_converters.dart';
import 'database_migrations.dart';
import 'tables/cleaning_sessions.dart';
import 'tables/decision_events.dart';
import 'tables/media_refs.dart';
import 'tables/session_items.dart';
import 'tables/settings.dart';
import 'tables/trash_items.dart';
import 'tables/trash_operations.dart';

part 'app_database.g.dart';

/// Product v1. Open with the product connection, never the ENG-12 bootstrap file.
@DriftDatabase(
  tables: [
    MediaRefs,
    CleaningSessions,
    SessionItems,
    DecisionEvents,
    TrashOperations,
    TrashItems,
    Settings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => guardedMigrations(this);
}
