import 'package:drift/drift.dart';

import 'cleaning_sessions.dart';
import 'media_refs.dart';

@DataClassName('SessionItemRow')
class SessionItems extends Table {
  @override
  String get tableName => 'session_item';

  TextColumn get sessionId =>
      text().references(CleaningSessions, #id, onDelete: KeyAction.restrict)();
  TextColumn get mediaId =>
      text().references(MediaRefs, #id, onDelete: KeyAction.restrict)();
  IntColumn get ordinal => integer()();

  /// NULL is unreviewed, including undo back to the initial state.
  TextColumn get decision => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {sessionId, mediaId};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {sessionId, ordinal},
  ];

  @override
  List<String> get customConstraints => [
    'CHECK (ordinal >= 0)',
    "CHECK (decision IS NULL OR decision IN ('keep', 'candidate'))",
  ];
}
