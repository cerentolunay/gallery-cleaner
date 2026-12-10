import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/infrastructure/database/database_connection.dart';

const _databaseDirectory = databaseDirectoryName;
const _resourceDirectory = 'android/app/src/main/res/xml';

String _readXml(String path) =>
    File(path).readAsStringSync().replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');

String _section(String xml, String name) {
  final match = RegExp('<$name\\b[^>]*>([\\s\\S]*?)</$name>').firstMatch(xml);
  expect(match, isNotNull, reason: 'Missing <$name> backup section');
  return match!.group(1)!;
}

void _expectDatabaseExcluded(String section) {
  final exclusions = RegExp(
    r'<exclude\b[^>]*/>',
  ).allMatches(section).map((match) => match.group(0)!);
  expect(
    exclusions.any(
      (tag) =>
          RegExp(r'\bdomain\s*=\s*"file"').hasMatch(tag) &&
          RegExp('\\bpath\\s*=\\s*"$_databaseDirectory"').hasMatch(tag),
    ),
    isTrue,
    reason: 'Exclude the complete filesDir database directory and sidecars',
  );
}

void main() {
  test('manifest selects legacy and Android 12+ backup rules', () {
    final manifest = _readXml('android/app/src/main/AndroidManifest.xml');
    final application = RegExp(
      r'<application\b[^>]*>',
    ).firstMatch(manifest)!.group(0)!;
    expect(
      application,
      contains('android:fullBackupContent="@xml/backup_rules"'),
    );
    expect(
      application,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
  });

  test('legacy backup excludes database files and SQLite sidecars', () {
    final rules = _readXml('$_resourceDirectory/backup_rules.xml');
    _expectDatabaseExcluded(_section(rules, 'full-backup-content'));
  });

  test('cloud backup and device transfer both exclude local database', () {
    final rules = _readXml('$_resourceDirectory/data_extraction_rules.xml');
    final extraction = _section(rules, 'data-extraction-rules');
    _expectDatabaseExcluded(_section(extraction, 'cloud-backup'));
    _expectDatabaseExcluded(_section(extraction, 'device-transfer'));
  });
}
