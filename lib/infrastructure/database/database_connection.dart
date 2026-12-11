import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

/// Must match both Android backup policies, including SQLite sidecar files.
const databaseDirectoryName = 'gallery_cleaner_database';

/// Isolated from ENG-13's first version of the actual product database.
const bootstrapDatabaseName = 'eng12_bootstrap';

const appDatabaseName = 'gallery_cleaner';

/// Crash leftovers contain only an unfinished metadata draft and are cleared
/// before another snapshot is prepared. This is never a product database.
const snapshotStagingDatabaseName = 'session_snapshot_stage';

QueryExecutor openAppDatabaseConnection() => _openDatabase(appDatabaseName);

QueryExecutor openSnapshotStagingConnection() =>
    _openDatabase(snapshotStagingDatabaseName);

QueryExecutor openBootstrapDatabaseConnection() =>
    _openDatabase(bootstrapDatabaseName);

QueryExecutor _openDatabase(String name) {
  // iOS needs verified backup exclusion and a Mac/device check before enabling
  // this opener. Injected executors remain usable in platform-independent tests.
  if (!Platform.isAndroid) {
    throw UnsupportedError('Database platform not yet validated');
  }
  return driftDatabase(
    name: name,
    native: const DriftNativeOptions(databaseDirectory: _privateDirectory),
  );
}

Future<Directory> _privateDirectory() async {
  final support = await getApplicationSupportDirectory();
  final directory = Directory(
    '${support.path}${Platform.pathSeparator}$databaseDirectoryName',
  );
  return directory.create(recursive: true);
}
