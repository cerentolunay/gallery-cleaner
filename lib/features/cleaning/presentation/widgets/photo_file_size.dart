import 'package:intl/intl.dart';

/// Formats known metadata only. It does not describe reclaimed storage.
String photoFileSize(int bytes, String locale) {
  const units = ['B', 'kB', 'MB', 'GB', 'TB', 'PB', 'EB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value.abs() >= 1000 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  return '${NumberFormat(unit == 0 ? '0' : '0.#', locale).format(value)} ${units[unit]}';
}
