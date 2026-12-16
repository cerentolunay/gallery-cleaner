import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'shared/widgets/gallery_diagnostic_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart' as pm;
import 'app/presentation/app_trash_recovery.dart';
import 'core/clock.dart';
import 'features/cleaning/application/eng21_orchestration_probe.dart';
import 'features/cleaning/application/reconcile_trash.dart';
import 'features/cleaning/data/android_eng21_fixture_store.dart';
import 'features/cleaning/data/drift_trash_operation_repository.dart';
import 'features/cleaning/data/drift_trash_recovery_repository.dart';
import 'features/cleaning/domain/eng21_fixture_port.dart';
import 'features/cleaning/domain/trash_operation_repository.dart';
import 'features/cleaning/trash_execution_providers.dart';
import 'features/cleaning/trash_recovery_providers.dart';
import 'features/gallery/data/android_gallery_permission_gateway.dart';
import 'features/gallery/data/device_gallery_repository.dart';
import 'infrastructure/database/app_database.dart';
import 'platform/trash_channel.dart';

String _nonce() => List.generate(
  16,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();

class _Clock implements Clock {
  const _Clock();
  @override
  DateTime now() => DateTime.now().toUtc();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode || !Platform.isAndroid) {
    runApp(
      const GalleryDiagnosticApp(
        home: Scaffold(body: Center(child: Text('Android debug test hedefi.'))),
      ),
    );
    return;
  }
  try {
    await pm.PhotoManager.setLog(false);
    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/gallery_cleaner_database');
    await directory.create(recursive: true);
    // Same schema, dedicated persistent acceptance file. No delete/reset path.
    final db = AppDatabase(
      NativeDatabase(File('${directory.path}/eng21_acceptance.sqlite')),
    );
    final permissions = AndroidGalleryPermissionGateway();
    final fixtures = AndroidEng21FixtureStore(database: db);
    const receiptTest = bool.fromEnvironment('ENG22_RECEIPT_TEST');
    if (receiptTest) await fixtures.catalog();
    late Eng21OrchestrationProbe probe;
    bool foreground() =>
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    final gallery = DeviceGalleryRepository(
      permissions: permissions,
      isCurrent: () => foreground() && probe.hasAccess,
    );
    const gateway = TrashChannel(timeout: Duration(minutes: 5));
    probe = Eng21OrchestrationProbe(
      fixtures: fixtures,
      repository: DriftTrashOperationRepository(
        database: db,
        clock: const _Clock(),
      ),
      gallery: gallery,
      gateway: gateway,
      permissions: permissions,
      newNonce: _nonce,
      nativeTimeout: const Duration(minutes: 5, seconds: 5),
      isForeground: foreground,
      holdSecondCancellation: receiptTest,
      recovery: (observed, lock) => ReconcileTrash(
        repository: DriftTrashRecoveryRepository(
          database: db,
          clock: const _Clock(),
        ),
        gateway: observed,
        permissions: permissions,
        newNonce: _nonce,
        workLock: lock,
      ),
    );
    final screen = GalleryDiagnosticApp(
      home: Eng21ProbeScreen(probe: probe, close: db.close),
    );
    runApp(
      receiptTest
          ? ProviderScope(
              overrides: [
                trashWorkLockProvider.overrideWithValue(probe.workLock),
                reconcileTrashProvider.overrideWithValue(
                  probe.createRecovery(),
                ),
              ],
              child: AppTrashRecovery(child: screen),
            )
          : screen,
    );
  } catch (_) {
    runApp(
      const GalleryDiagnosticApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Test ortamı açılamadı. Kayıtlar silinmedi, işlem başlatılmadı.',
            ),
          ),
        ),
      ),
    );
  }
}

class Eng21ProbeScreen extends StatefulWidget {
  const Eng21ProbeScreen({super.key, required this.probe, required this.close});
  final Eng21OrchestrationProbe probe;
  final Future<void> Function() close;
  @override
  State<Eng21ProbeScreen> createState() => _ProbeState();
}

class _ProbeState extends State<Eng21ProbeScreen> with WidgetsBindingObserver {
  Eng21OrchestrationProbe get probe => widget.probe;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    probe.onChanged = () {
      if (mounted) setState(() {});
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(probe.initialize());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    probe.dispose();
    unawaited(widget.close().catchError((Object _) {}));
    super.dispose();
  }

  Future<void> confirm() async {
    final scenario = probe.progress?.next;
    if (scenario == null) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yalnız test görselleri'),
        content: Text(
          '${scenario.label}\nBu adım yalnız ${scenario.count} üretilmiş geometrik görseli kapsar. Android her parti için ayrıca soracak. Kalıcı silme yapılmaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sistem onayına geç'),
          ),
        ],
      ),
    );
    if (mounted) await probe.run(confirmed: accepted == true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ENG-21 · Toplu işlem testi')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Ayrı test paketi ve test veritabanı. Kişisel albümler listelenmez. Normal uygulamanın taşıma kapısı kapalı kalır.',
          ),
          const SizedBox(height: 12),
          Text(probe.message),
          Text(
            'Test görseli: ${probe.count} · erişim: ${probe.hasAccess ? 'açık' : 'kapalı'}',
          ),
          Text(
            'Gateway isteği: ${probe.requestCount} · salt okunur kontrol: ${probe.reconcileCount}',
          ),
          for (final entry
              in (probe.progress?.reports ??
                      const <Eng21Scenario, TrashExecutionReport>{})
                  .entries)
            Text(
              '${entry.key.name}: başarılı ${entry.value.success}, iptal ${entry.value.cancelled}, gönderilmeyen ${entry.value.notRequested}, belirsiz ${entry.value.unknown}',
            ),
          Text('Bekleyen kayıt: ${probe.progress?.pending ?? false}'),
          OutlinedButton(
            onPressed: probe.busy ? null : probe.prepare,
            child: const Text('201 test görselini hazırla'),
          ),
          OutlinedButton(
            onPressed: probe.busy || probe.count != 201
                ? null
                : probe.requestPermission,
            child: const Text('Test fotoğrafları için izin iste'),
          ),
          FilledButton(
            onPressed: probe.canRun ? confirm : null,
            child: Text(
              probe.progress?.next?.label ??
                  (probe.progress?.complete == true
                      ? 'Tüm test senaryoları tamamlandı'
                      : 'Yeni işlem kapalı'),
            ),
          ),
          OutlinedButton(
            onPressed: probe.busy ? null : probe.refresh,
            child: const Text('Mevcut kayıtları oku'),
          ),
          OutlinedButton(
            onPressed: probe.busy ? null : probe.reconcile,
            child: const Text('Yalnız durumu doğrula'),
          ),
        ],
      ),
    ),
  );
}
