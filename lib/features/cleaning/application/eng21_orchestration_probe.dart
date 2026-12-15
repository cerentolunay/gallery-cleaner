import 'dart:async';

import '../../../core/result.dart';
import '../../gallery/domain/gallery_permission_gateway.dart';
import '../../gallery/domain/gallery_repository.dart';
import '../../gallery/domain/media_id.dart';
import '../../gallery/domain/media_ref.dart';
import '../domain/eng21_fixture_port.dart';
import '../domain/review_repository.dart';
import '../domain/trash_gateway.dart';
import '../domain/trash_operation_repository.dart';
import '../domain/trash_result.dart';
import 'execute_trash.dart';
import 'reconcile_trash.dart';
import 'trash_work_lock.dart';

/// Debug acceptance controller; the ordinary product gate stays false.
final class Eng21OrchestrationProbe {
  Eng21OrchestrationProbe({
    required this.fixtures,
    required this.repository,
    required this.gallery,
    required this.gateway,
    required this.permissions,
    required this.recovery,
    required this.newNonce,
    this.nativeTimeout = const Duration(seconds: 65),
    bool Function()? isForeground,
    bool holdSecondCancellation = false,
  }) : isForeground = isForeground ?? (() => true) {
    _observed = _ObservedGateway(
      gateway,
      fixtures,
      () => onChanged?.call(),
      afterReceipt: holdSecondCancellation
          ? (request, receipt) async {
              if (request != 2 ||
                  receipt.items.isEmpty ||
                  receipt.items.values.any(
                    (item) => item.status != TrashItemStatus.cancelled,
                  )) {
                return;
              }
              message = 'ENG22_RECEIPT_READY';
              onChanged?.call();
              // The device test stops this process before Flutter stores the
              // already durable Android cancellation.
              await Completer<void>().future;
            }
          : null,
    );
  }
  final Eng21FixturePort fixtures;
  final TrashOperationRepository repository;
  final GalleryRepository gallery;
  final TrashGateway gateway;
  final GalleryPermissionGateway permissions;
  final ReconcileTrash Function(TrashGateway gateway, TrashWorkLock lock)
  recovery;
  final String Function() newNonce;
  final Duration nativeTimeout;
  final bool Function() isForeground;
  final workLock = TrashWorkLock();
  late final _ObservedGateway _observed;
  List<MediaId> _ids = const [];
  Eng21FixtureProgress? progress;
  bool busy = false, hasAccess = false, disposed = false;
  String message = 'Yalnız bu testin 201 geometrik görseli kullanılacak.';
  void Function()? onChanged;
  int get count => _ids.length;
  int get requestCount => _observed.requests;
  int get reconcileCount => _observed.reconciles;
  ReconcileTrash createRecovery() => recovery(_observed, workLock);
  bool get current => !disposed && hasAccess && isForeground();
  bool get canRun => !busy && current && count == 201 && progress?.next != null;
  Future<void> _access() async {
    final result = await permissions.check();
    hasAccess =
        result is Success<GalleryPermissionAccess> && result.value.hasAccess;
  }

  Future<void> _reload() async {
    final ids = await fixtures.catalog();
    _ids = ids ?? const [];
    progress = await fixtures.inspect();
    await _access();
  }

  Future<void> _action(Future<void> Function() action) async {
    if (busy || disposed) return;
    busy = true;
    onChanged?.call();
    try {
      await action();
    } catch (_) {
      _ids = const [];
      message =
          'Test kontrolü tamamlanamadı. Otomatik taşıma veya tekrar yok; yalnız mevcut durumu oku.';
      try {
        progress = await fixtures.inspect();
      } catch (_) {
        progress = null;
      }
    } finally {
      busy = false;
      if (!disposed) onChanged?.call();
    }
  }

  Future<void> initialize() => _action(() async {
    await gateway.capabilities();
    await _reload();
    message = progress?.pending == true
        ? 'Bekleyen işlem korundu. Yalnız durumu doğrula.'
        : 'Mevcut test kaydı okundu; işlem başlatılmadı.';
  });
  Future<void> prepare() => _action(() async {
    if ((await fixtures.inspect()).pending) {
      message = 'Bekleyen işlem varken yeni görsel oluşturulmaz.';
      return;
    }
    final ids = await fixtures.catalog(prepare: true);
    if (ids == null || ids.length != 201) {
      throw StateError('Synthetic fixtures unavailable');
    }
    _ids = ids;
    progress = await fixtures.inspect();
    await _access();
    message =
        '201 test görseli ve içerik hash kontrolü hazır. Taşıma isteği yapılmadı.';
  });
  Future<void> requestPermission() => _action(() async {
    if (count != 201) {
      message = 'Önce 201 test görselini hazırla.';
      return;
    }
    await permissions.request();
    await _access();
    message = hasAccess
        ? 'Fotoğraf erişimi doğrulandı.'
        : 'Fotoğraf erişimi kapalı; işlem başlatılmaz.';
  });
  Future<void> refresh() => _action(() async {
    await _reload();
    message = 'Yalnız mevcut katalog ve veritabanı okundu; taşıma isteği yok.';
  });
  Future<void> reconcile() => _action(() async {
    await _reload();
    if (count != 201) throw StateError('Existing synthetic catalog required');
    await createRecovery()();
    progress = await fixtures.inspect();
    message = progress!.pending
        ? 'Belirsizlik korunuyor. Yeni taşıma isteği gönderilmedi.'
        : 'Mevcut işlem salt okunur doğrulandı. Yeni taşıma isteği gönderilmedi.';
  });
  Future<void> run({required bool confirmed}) => _action(() async {
    if (!confirmed) {
      final before = await fixtures.inspect();
      final requestsBefore = requestCount;
      final result =
          await ExecuteTrash(
            repository: repository,
            gallery: gallery,
            gateway: _observed,
            newNonce: newNonce,
            enabled: true,
            nativeTimeout: nativeTimeout,
            workLock: workLock,
          )(
            ReviewSnapshot(
              sessionId: 'eng21-unsubmitted',
              revision: 0,
              media: _ids,
              knownBytes: 0,
              unknownSizes: count,
            ),
            confirmed: false,
            isCurrent: () => current,
          );
      final after = await fixtures.inspect();
      if (result is! Failed<TrashExecutionReport> ||
          result.failure != Failure.cancelled ||
          after.operations != before.operations ||
          requestCount != requestsBefore) {
        throw StateError('App cancel invariant failed');
      }
      progress = after;
      message = 'APP_CANCEL_OK · yeni işlem yok, yeni native çağrı yok.';
      return;
    }
    await _reload();
    final scenario = progress?.next;
    if (scenario == null || !current || count != 201) {
      message = 'Yeni test işlemi engellendi; mevcut sonuç korunuyor.';
      return;
    }
    final verified = await fixtures.catalog(verify: true);
    if (verified == null ||
        verified.length != _ids.length ||
        List.generate(
          _ids.length,
          (i) => verified[i] != _ids[i],
        ).any((v) => v)) {
      throw StateError('Synthetic scope changed');
    }
    final selected = scenario == Eng21Scenario.completeRemaining
        ? _ids.skip(100).toList()
        : _ids;
    final media = <MediaRef>[];
    for (final id in selected) {
      final value = await gallery.resolve(id);
      if (!current ||
          value is! Success<MediaRef?> ||
          value.value?.id != id ||
          value.value?.isFavorite != false) {
        throw StateError('Synthetic media unavailable');
      }
      media.add(value.value!);
    }
    final snapshot = await fixtures.stage(scenario, media);
    final requestsBefore = requestCount;
    message = '${scenario.label} · veritabanı ve sistem sonucu bekleniyor.';
    onChanged?.call();
    final result =
        await ExecuteTrash(
          repository: repository,
          gallery: gallery,
          gateway: _observed,
          newNonce: newNonce,
          enabled: true,
          nativeTimeout: nativeTimeout,
          workLock: workLock,
        )(
          snapshot,
          confirmed: true,
          isCurrent: () => current,
          refreshAccess: () async {
            // Safety for a mistaken OS action in this scripted acceptance only.
            // This scenario never asks for more system windows than its test plan.
            if (requestCount - requestsBefore >= scenario.maxRequests) {
              return false;
            }
            await _access();
            return current;
          },
        );
    progress = await fixtures.inspect();
    if (result is Failed<TrashExecutionReport>) {
      message =
          'İşlem sonucu belirsiz veya kullanılamıyor; tekrar gönderilmedi. Yalnız durumu doğrula.';
      return;
    }
    final report = (result as Success<TrashExecutionReport>).value;
    final stored = progress!.reports[scenario];
    if (stored == null ||
        stored.success != report.success ||
        stored.cancelled != report.cancelled ||
        stored.notRequested != report.notRequested ||
        stored.unknown != report.unknown ||
        stored.failed != report.failed) {
      throw StateError('Persisted result mismatch');
    }
    message = scenario.accepts(report)
        ? 'SCENARIO_OK · başarılı ${report.success}, iptal ${report.cancelled}, gönderilmeyen ${report.notRequested}, belirsiz ${report.unknown}.'
        : 'Beklenen test sonucu oluşmadı; mevcut sonuç korunuyor, otomatik yeni deneme yok.';
  });
  void dispose() {
    disposed = true;
    onChanged = null;
  }
}

final class _ObservedGateway implements TrashGateway, TrashConfirmationGate {
  _ObservedGateway(
    this.inner,
    this.fixtures,
    this.changed, {
    this.afterReceipt,
  });
  final Future<void> Function(int request, TrashResult receipt)? afterReceipt;
  final TrashGateway inner;
  final Eng21FixturePort fixtures;
  final void Function() changed;
  int requests = 0, reconciles = 0;
  @override
  Future<TrashCapability> capabilities() => inner.capabilities();
  @override
  Future<bool> waitUntilReady() => inner is TrashConfirmationGate
      ? (inner as TrashConfirmationGate).waitUntilReady()
      : Future.value(true);
  @override
  Future<TrashResult> requestTrash({
    required String operationId,
    required List<MediaId> assetIds,
  }) async {
    if (!await fixtures.committed(operationId, assetIds)) {
      throw StateError('REQUESTED snapshot not committed');
    }
    requests++;
    changed();
    final receipt = await inner.requestTrash(
      operationId: operationId,
      assetIds: assetIds,
    );
    await afterReceipt?.call(requests, receipt);
    return receipt;
  }

  @override
  Future<TrashResult> reconcile({
    required String operationId,
    required List<MediaId> assetIds,
  }) {
    if (!assetIds.every(fixtures.contains)) {
      throw StateError('Synthetic scope required');
    }
    reconciles++;
    changed();
    return inner.reconcile(operationId: operationId, assetIds: assetIds);
  }
}
