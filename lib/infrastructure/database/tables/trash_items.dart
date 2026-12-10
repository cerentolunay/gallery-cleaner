import 'package:drift/drift.dart';

import '../database_converters.dart';
import 'media_refs.dart';
import 'trash_operations.dart';

@DataClassName('TrashItemRow')
class TrashItems extends Table {
  @override
  String get tableName => 'trash_item';

  TextColumn get operationId =>
      text().references(TrashOperations, #id, onDelete: KeyAction.restrict)();
  TextColumn get mediaId =>
      text().references(MediaRefs, #id, onDelete: KeyAction.restrict)();
  TextColumn get status => text()();
  TextColumn get errorCode => text().nullable()();
  IntColumn get verifiedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => {operationId, mediaId};

  @override
  List<String> get customConstraints => [
    "CHECK (status IN ('success', 'cancelled', 'failed', 'unknown'))",
    "CHECK (error_code IS NULL OR error_code IN ('permissionDenied', "
        "'unsupported', 'missingAsset', 'busy', 'platformFailure', 'unknown'))",
  ];
}
