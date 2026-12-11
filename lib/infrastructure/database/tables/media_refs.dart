import 'package:drift/drift.dart';

import '../database_converters.dart';

@DataClassName('MediaRefRow')
@TableIndex(name: 'media_ref_captured_at', columns: {#capturedAt})
class MediaRefs extends Table {
  @override
  String get tableName => 'media_ref';

  TextColumn get id => text()();
  TextColumn get platform => text()();
  TextColumn get nativeId => text()();
  TextColumn get volume => text()
      .withDefault(const Constant(''))
      .map(const NormalizedVolumeConverter())();
  IntColumn get capturedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  IntColumn get bytes => integer().nullable()();
  BoolColumn get favorite => boolean().nullable()();
  IntColumn get lastSeenAt => integer().map(const UtcDateTimeConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {platform, nativeId, volume},
  ];

  @override
  List<String> get customConstraints => [
    "CHECK (platform IN ('android', 'ios'))",
    'CHECK (width IS NULL OR width >= 0)',
    'CHECK (height IS NULL OR height >= 0)',
    'CHECK (bytes IS NULL OR bytes >= 0)',
  ];
}
