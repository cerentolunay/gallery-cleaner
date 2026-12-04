import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/trash_probe_gateway.dart';
import '../trash_probe_providers.dart';

class TrashProbeScreen extends ConsumerStatefulWidget {
  const TrashProbeScreen({super.key});
  @override
  ConsumerState<TrashProbeScreen> createState() => _TrashProbeScreenState();
}

class _TrashProbeScreenState extends ConsumerState<TrashProbeScreen> {
  TrashProbeSnapshot? _snapshot;
  bool _busy = false;
  int _sequence = 0;

  @override
  void initState() {
    super.initState();
    _run(() => ref.read(trashProbeGatewayProvider).snapshot());
  }

  Future<void> _run(Future<TrashProbeSnapshot> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    TrashProbeSnapshot result;
    try {
      result = await action();
    } catch (_) {
      result = const TrashProbeSnapshot(TrashProbeStatus.unknown);
    }
    if (!mounted) return;
    setState(() {
      _snapshot = result;
      _busy = false;
    });
  }

  Future<void> _confirm() async {
    if (_busy || _snapshot?.canRequest != true) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm synthetic fixture only'),
        content: const Text(
          'Move only eng06_fixture.png in the ENG-06 fixture folder to the '
          'system trash? Android will ask for separate authorization. '
          'No permanent deletion is available.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep fixture'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm fixture trash request'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    final id = 'eng06-${DateTime.now().microsecondsSinceEpoch}-${++_sequence}';
    await _run(
      () => ref
          .read(trashProbeGatewayProvider)
          .requestTrash(operationId: id, confirmed: true),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ENG-06 safe trash probe')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Only the generated ENG-06 fixture is eligible. No gallery selection or permanent deletion.',
          ),
          const Text('Fixture: eng06_fixture.png'),
          if (_busy) const LinearProgressIndicator(),
          Text('Status: ${_snapshot?.status.name ?? "loading"}'),
          Text('Verified: ${_snapshot?.verified ?? false}'),
          if (_snapshot?.status == TrashProbeStatus.unknown)
            const Text(
              'Uncertain operation. New requests are blocked. Check status without retrying trash.',
            ),
          FilledButton(
            onPressed: _busy || _snapshot?.canRequest != true ? null : _confirm,
            child: const Text('Review fixture trash request'),
          ),
          OutlinedButton(
            onPressed: _busy || _snapshot?.status == TrashProbeStatus.unknown
                ? null
                : () => _run(
                    () =>
                        ref.read(trashProbeGatewayProvider).requestPermission(),
                  ),
            child: const Text('Request photo read permission'),
          ),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => _run(
                    () => ref.read(trashProbeGatewayProvider).snapshot(),
                  ),
            child: const Text('Refresh fixture status'),
          ),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => _run(
                    () => ref.read(trashProbeGatewayProvider).reconcile(),
                  ),
            child: const Text('Reconcile without retry'),
          ),
        ],
      ),
    ),
  );
}
