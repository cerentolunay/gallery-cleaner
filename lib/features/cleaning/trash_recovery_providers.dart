import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/database_providers.dart';
import '../../core/clock.dart';
import '../../core/result.dart';
import '../gallery/gallery_permission_providers.dart';
import 'application/reconcile_trash.dart';
import 'data/drift_trash_recovery_repository.dart';
import 'domain/trash_recovery_repository.dart';
import 'trash_execution_providers.dart';
import 'trash_gateway_provider.dart';

final trashRecoveryRepositoryProvider = Provider<TrashRecoveryRepository>(
  (ref) => DriftTrashRecoveryRepository(
    database: ref.watch(appDatabaseProvider),
    clock: const _RecoveryClock(),
  ),
);
final reconcileTrashProvider = Provider<ReconcileTrash>(
  (ref) => ReconcileTrash(
    repository: ref.watch(trashRecoveryRepositoryProvider),
    gateway: ref.watch(trashGatewayProvider),
    permissions: ref.watch(galleryPermissionGatewayProvider),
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

final class TrashRecoveryState {
  const TrashRecoveryState({
    this.busy = false,
    this.checked = false,
    this.blocked = false,
    this.failure,
    this.report,
  });
  final bool busy, checked, blocked;
  final Failure? failure;
  final TrashRecoveryReport? report;
}

final trashRecoveryControllerProvider =
    NotifierProvider<TrashRecoveryController, TrashRecoveryState>(
      TrashRecoveryController.new,
    );

class TrashRecoveryController extends Notifier<TrashRecoveryState> {
  @override
  TrashRecoveryState build() => const TrashRecoveryState();
  void markPending() {
    state = TrashRecoveryState(
      checked: true,
      blocked: true,
      report: state.report,
    );
  }

  Future<void> check() async {
    if (state.busy || ref.read(trashWorkLockProvider).busy) return;
    final previous = state;
    state = TrashRecoveryState(
      busy: true,
      checked: state.checked,
      blocked: state.blocked,
      report: state.report,
    );
    Result<TrashRecoveryReport> result;
    try {
      result = await ref.read(reconcileTrashProvider)();
    } catch (_) {
      result = const Failed(Failure.storageUnavailable);
    }
    if (!ref.mounted) return;
    if (result is Success<TrashRecoveryReport>) {
      state = TrashRecoveryState(
        checked: true,
        blocked: result.value.blocked,
        report: result.value,
      );
    } else {
      final failure = (result as Failed<TrashRecoveryReport>).failure;
      state = failure == Failure.busy
          ? previous
          : TrashRecoveryState(
              checked: true,
              blocked: true,
              failure: failure,
              report: previous.report,
            );
    }
  }
}

class _RecoveryClock implements Clock {
  const _RecoveryClock();
  @override
  DateTime now() => DateTime.now().toUtc();
}
