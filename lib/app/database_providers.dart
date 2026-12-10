import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../infrastructure/database/app_database.dart';
import '../infrastructure/database/database_connection.dart';

typedef DatabaseExecutorFactory = QueryExecutor Function();

final databaseExecutorFactoryProvider = Provider<DatabaseExecutorFactory>(
  (ref) => openBootstrapDatabaseConnection,
);

/// Lazy application-scope ownership. UI never opens a connection itself.
/// ENG-13 supplies product schema/connection before durable feature integration.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(ref.watch(databaseExecutorFactoryProvider)());
  ref.onDispose(database.close);
  return database;
});
