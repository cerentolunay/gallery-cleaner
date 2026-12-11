import 'package:drift/drift.dart';

import '../database_converters.dart';
import 'cleaning_sessions.dart';
import 'media_refs.dart';
import 'session_items.dart';

/// Each event references an existing [SessionItems] membership as well as IDs.
@DataClassName('DecisionEventRow')
class DecisionEvents extends Table {
  @override
  String get tableName => 'decision_event';

  TextColumn get eventId => text()();
  TextColumn get sessionId =>
      text().references(CleaningSessions, #id, onDelete: KeyAction.restrict)();
  TextColumn get mediaId =>
      text().references(MediaRefs, #id, onDelete: KeyAction.restrict)();
  TextColumn get previousDecision => text().nullable()();
  TextColumn get newDecision => text().nullable()();
  IntColumn get sequence => integer()();
  IntColumn get createdAt => integer().map(const UtcDateTimeConverter())();
  TextColumn get undoTarget => text().nullable().references(
    DecisionEvents,
    #eventId,
    onDelete: KeyAction.restrict,
  )();

  @override
  Set<Column<Object>> get primaryKey => {eventId};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {sessionId, sequence},
  ];

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (session_id, media_id) '
        'REFERENCES session_item(session_id, media_id) ON DELETE RESTRICT',
    'CHECK (sequence >= 0)',
    "CHECK (previous_decision IS NULL OR previous_decision IN ('keep', 'candidate'))",
    "CHECK (new_decision IS NULL OR new_decision IN ('keep', 'candidate'))",
    'CHECK (undo_target IS NULL OR undo_target <> event_id)',
  ];
}
