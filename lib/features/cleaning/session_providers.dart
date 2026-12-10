import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/database_providers.dart';
import '../../core/clock.dart';
import '../../core/result.dart';
import '../../infrastructure/database/database_connection.dart';
import '../../infrastructure/database/snapshot_staging_database.dart';
import '../gallery/gallery_repository_providers.dart';
import 'application/session_controller.dart';
import 'data/drift_session_repository.dart';
import 'domain/cleaning_session.dart';
import 'domain/session_repository.dart';

final snapshotExecutorFactoryProvider = Provider<DatabaseExecutorFactory>(
  (ref) => openSnapshotStagingConnection,
);

/// One staging owner per application scope; connection and cleanup stay private.
final snapshotStagingDatabaseProvider = Provider<SnapshotStagingDatabase>((
  ref,
) {
  final database = SnapshotStagingDatabase(
    ref.watch(snapshotExecutorFactoryProvider)(),
  );
  ref.onDispose(database.close);
  return database;
});

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => DriftSessionRepository(
    database: ref.watch(appDatabaseProvider),
    staging: ref.watch(snapshotStagingDatabaseProvider),
    gallery: ref.watch(galleryRepositoryProvider),
    clock: const _SystemClock(),
    newId: _newId,
  ),
);

final sessionControllerProvider = Provider<SessionController>(
  (ref) => SessionController(ref.watch(sessionRepositoryProvider)),
);

/// Router construction never opens SQLite or enumerates the gallery.
final sessionLifecycleProvider = Provider<SessionLifecycle>(
  (ref) => _LazySessionLifecycle(() => ref.read(sessionControllerProvider)),
);

class _SystemClock implements Clock {
  const _SystemClock();
  @override
  DateTime now() => DateTime.now().toUtc();
}

String _newId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

final class _LazySessionLifecycle implements SessionLifecycle {
  const _LazySessionLifecycle(this.controller);
  final SessionController Function() controller;
  @override
  Future<Result<CleaningSession?>> load(String id) => controller().load(id);
  @override
  Future<Result<CleaningSession>> pause(String id) => controller().pause(id);
  @override
  Future<Result<CleaningSession>> resume(String id) => controller().resume(id);
}
