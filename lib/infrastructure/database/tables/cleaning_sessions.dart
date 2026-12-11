import 'package:drift/drift.dart';

import '../database_converters.dart';

@DataClassName('CleaningSessionRow')
@TableIndex(name: 'cleaning_session_status', columns: {#status})
class CleaningSessions extends Table {
  @override
  String get tableName => 'cleaning_session';

  TextColumn get id => text()();
  TextColumn get status => text()();
  TextColumn get filterJson => text()();
  IntColumn get createdAt => integer().map(const UtcDateTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcDateTimeConverter())();
  IntColumn get cursor => integer().nullable()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (status IN ('active', 'paused', 'review', 'executing', "
        "'completed', 'partial', 'recoveryRequired'))",
    'CHECK (cursor IS NULL OR cursor >= 0)',
    'CHECK (revision >= 0)',
  ];
}
