import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/database_providers.dart';
import '../../core/clock.dart';
import '../gallery/gallery_repository_providers.dart';
import 'application/execute_trash.dart';
import 'application/trash_work_lock.dart';
import 'data/drift_trash_operation_repository.dart';
import 'domain/trash_operation_repository.dart';
import 'trash_gateway_provider.dart';

/// Production stays closed until the product orchestration and recovery device
/// acceptance is complete. Bridge capability alone cannot open this safety gate.
/// Tests explicitly override it with synthetic galleries and fake gateways.
final trashExecutionEnabledProvider = Provider<bool>((ref) => false);
final trashWorkLockProvider = Provider<TrashWorkLock>((ref) => TrashWorkLock());

final trashOperationRepositoryProvider = Provider<TrashOperationRepository>(
  (ref) => DriftTrashOperationRepository(
    database: ref.watch(appDatabaseProvider),
    clock: const _TrashClock(),
  ),
);

final executeTrashProvider = Provider<ExecuteTrash>(
  (ref) => ExecuteTrash(
    repository: ref.watch(trashOperationRepositoryProvider),
    gallery: ref.watch(galleryRepositoryProvider),
    gateway: ref.watch(trashGatewayProvider),
    enabled: ref.watch(trashExecutionEnabledProvider),
    workLock: ref.watch(trashWorkLockProvider),
    newNonce: () {
      final random = Random.secure();
      return List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
    },
  ),
);

class _TrashClock implements Clock {
  const _TrashClock();
  @override
  DateTime now() => DateTime.now().toUtc();
}
