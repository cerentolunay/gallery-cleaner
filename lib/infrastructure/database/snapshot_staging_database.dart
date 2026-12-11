import 'package:drift/drift.dart';

import 'database_migrations.dart';

part 'snapshot_staging_database.g.dart';

/// Transient metadata in its own private disk database, outside product v1.
@DriftDatabase(tables: [SnapshotStagingItems])
class SnapshotStagingDatabase extends _$SnapshotStagingDatabase {
  SnapshotStagingDatabase(super.executor);

  // Shared across repository instances rebuilt for a new gallery access scope.
  bool _snapshotBusy = false;

  bool tryAcquireSnapshot() {
    if (_snapshotBusy) return false;
    _snapshotBusy = true;
    return true;
  }

  void releaseSnapshot() => _snapshotBusy = false;

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => guardedMigrations(this);
}

@DataClassName('SnapshotStagingItem')
@TableIndex.sql(
  'CREATE INDEX snapshot_staging_order ON snapshot_staging_item '
  '(captured_at DESC, platform, volume, native_id)',
)
class SnapshotStagingItems extends Table {
  @override
  String get tableName => 'snapshot_staging_item';

  IntColumn get ordinal => integer()();
  TextColumn get platform => text()();
  TextColumn get nativeId => text()();
  TextColumn get volume => text()();
  IntColumn get capturedAt => integer().nullable()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  IntColumn get bytes => integer().nullable()();
  BoolColumn get favorite => boolean().nullable()();
  BoolColumn get cursorConsumed =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {ordinal};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {platform, nativeId, volume},
  ];

  @override
  List<String> get customConstraints => [
    'CHECK (ordinal >= 0)',
    "CHECK (platform IN ('android', 'ios'))",
    'CHECK (width IS NULL OR width >= 0)',
    'CHECK (height IS NULL OR height >= 0)',
    'CHECK (bytes IS NULL OR bytes >= 0)',
  ];
}
