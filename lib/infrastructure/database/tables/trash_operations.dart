import 'package:drift/drift.dart';

import '../database_converters.dart';
import 'cleaning_sessions.dart';

@DataClassName('TrashOperationRow')
@TableIndex(name: 'trash_operation_state', columns: {#state})
@TableIndex(
  name: 'trash_operation_session_state',
  columns: {#sessionId, #state},
)
class TrashOperations extends Table {
  @override
  String get tableName => 'trash_operation';

  TextColumn get id => text()();
  TextColumn get sessionId =>
      text().references(CleaningSessions, #id, onDelete: KeyAction.restrict)();

  /// Operation-state vocabulary is defined by the later trash orchestration.
  TextColumn get state => text()();
  IntColumn get requestedAt => integer().map(const UtcDateTimeConverter())();
  IntColumn get finishedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (length(state) > 0)'];
}
