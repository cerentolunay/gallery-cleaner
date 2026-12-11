import 'package:drift/drift.dart';

/// Store UTC instants with millisecond precision, independent of local timezone.
class UtcDateTimeConverter extends TypeConverter<DateTime, int> {
  const UtcDateTimeConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}

/// Nullable native volume input always becomes a non-null identity component.
class NormalizedVolumeConverter extends TypeConverter<String?, String> {
  const NormalizedVolumeConverter();

  @override
  String fromSql(String fromDb) => fromDb;

  @override
  String toSql(String? value) => value ?? '';
}
