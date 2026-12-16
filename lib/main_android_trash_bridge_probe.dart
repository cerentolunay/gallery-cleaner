import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'shared/widgets/gallery_diagnostic_app.dart';

import 'features/cleaning/application/android_trash_bridge_probe.dart';
import 'features/cleaning/data/android_trash_fixture_port.dart';
import 'features/gallery/data/android_gallery_permission_gateway.dart';
import 'platform/trash_channel.dart';

void main() => runApp(const GalleryDiagnosticApp(home: _ProbeScreen()));

class _ProbeScreen extends StatefulWidget {
  const _ProbeScreen();
  @override
  State<_ProbeScreen> createState() => _ProbeScreenState();
}

class _ProbeScreenState extends State<_ProbeScreen> {
  final probe = AndroidTrashBridgeProbe(
    gateway: const TrashChannel(),
    fixtures: const AndroidTrashFixturePort(),
    permissions: AndroidGalleryPermissionGateway(),
  );
  String status = 'No system request started.';
  bool busy = false;
  bool recreate = false;
  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) loadExisting();
      });
    }
  }

  Future<void> loadExisting() => action(() async {
    await probe.load();
    return probe.count == 100
        ? 'Existing catalog loaded. Reconcile without retry; no media was created.'
        : 'No existing fixture catalog. Nothing created or requested.';
  });
  Future<void> action(Future<String> Function() callback) async {
    setState(() => busy = true);
    try {
      final value = await callback();
      if (mounted) setState(() => status = value);
    } catch (_) {
      if (mounted) {
        setState(
          () => status = 'Fixture or platform unavailable. No automatic retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> review() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review synthetic fixture request'),
        content: const Text(
          'Only 100 generated cyan/magenta checker PNGs in GalleryCleaner_ENG19_Fixtures will be requested. Android will ask separately. Nothing is permanently deleted. First choose Cancel in the Android dialog.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep fixtures'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Open Android fixture confirmation'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await action(() => probe.request(recreate: recreate));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ENG-19 Android bridge probe')),
    body: !kDebugMode
        ? const Center(child: Text('Debug only.'))
        : SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Synthetic fixtures only. No personal gallery enumeration.',
                ),
                const SizedBox(height: 12),
                Text(status),
                Text('Pinned fixture count: ${probe.count}'),
                OutlinedButton(
                  onPressed: busy ? null : loadExisting,
                  child: const Text('Load existing catalog (read only)'),
                ),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => action(
                          () async =>
                              'Capability: ${(await probe.gateway.capabilities()).name}',
                        ),
                  child: const Text('Check capability'),
                ),
                OutlinedButton(
                  onPressed: busy ? null : () => action(probe.permission),
                  child: const Text('Request photo read permission'),
                ),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => action(() async {
                          await probe.load(prepare: true);
                          return 'Synthetic catalog checked. Existing operation requires reconcile.';
                        }),
                  child: const Text('Prepare or load 100 synthetic fixtures'),
                ),
                SwitchListTile(
                  value: recreate,
                  onChanged: busy
                      ? null
                      : (value) => setState(() => recreate = value),
                  title: const Text(
                    'Recreate Activity after native launch and pause',
                  ),
                ),
                FilledButton(
                  onPressed:
                      busy ||
                          probe.count != 100 ||
                          probe.unresolved ||
                          probe.completed
                      ? null
                      : review,
                  child: const Text('Review 100 fixture trash request'),
                ),
                OutlinedButton(
                  onPressed: busy ? null : () => action(probe.reconcile),
                  child: const Text('Reconcile without retry'),
                ),
              ],
            ),
          ),
  );
}
