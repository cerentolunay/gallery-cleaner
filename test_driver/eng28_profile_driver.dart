import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

import 'eng28_profile_contract.dart';

final class _Rpc {
  _Rpc(this.socket) {
    subscription = socket.listen((dynamic event) {
      final response = jsonDecode(event as String) as Map<String, dynamic>;
      final completion = pending.remove(response['id']);
      if (completion == null) return;
      if (response['error'] != null) {
        completion.completeError(StateError('Profile service request failed'));
      } else {
        completion.complete(response['result'] as Map<String, dynamic>);
      }
    });
  }
  final WebSocket socket;
  late final StreamSubscription<dynamic> subscription;
  final pending = <int, Completer<Map<String, dynamic>>>{};
  int nextId = 0;

  Future<Map<String, dynamic>> call(
    String method,
    Map<String, Object?> params,
  ) {
    final id = ++nextId;
    final completion = Completer<Map<String, dynamic>>();
    pending[id] = completion;
    socket.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': id,
        'method': method,
        'params': params,
      }),
    );
    return completion.future.timeout(const Duration(seconds: 20));
  }

  Future<void> close() async {
    await subscription.cancel();
    await socket.close();
  }
}

Future<Map<String, Object?>> _collectMemory() async {
  _Rpc? rpc;
  final samples = <Map<String, Object?>>[];
  try {
    final endpoint = Uri.parse(Platform.environment['VM_SERVICE_URL']!);
    final websocket = endpoint.scheme == 'ws'
        ? endpoint
        : endpoint.replace(
            scheme: endpoint.scheme == 'https' ? 'wss' : 'ws',
            path:
                '${endpoint.path.endsWith('/') ? endpoint.path : '${endpoint.path}/'}ws',
          );
    rpc = _Rpc(
      await WebSocket.connect(
        websocket.toString(),
      ).timeout(const Duration(seconds: 15)),
    );
    final vm = await rpc.call('getVM', {});
    final isolate =
        (vm['isolates'] as List).cast<Map>().singleWhere(
              (item) => item['name'] == 'main',
            )['id']
            as String;
    final elapsed = Stopwatch()..start();
    final seen = <int>{};
    while (elapsed.elapsed < const Duration(minutes: 12)) {
      Map<String, dynamic> checkpoint;
      try {
        checkpoint = await rpc.call('ext.eng28.checkpoint', {
          'isolateId': isolate,
        });
      } catch (_) {
        // The app can still be preparing its generated fixture before the
        // extension is registered. This is not a successful checkpoint.
        await Future<void>.delayed(const Duration(milliseconds: 200));
        continue;
      }
      final sequence = checkpoint['sequence'];
      if (sequence is int && sequence > 0 && seen.add(sequence)) {
        if (sequence != samples.length + 1 ||
            sequence > eng28CheckpointPhases.length ||
            checkpoint['phase'] != eng28CheckpointPhases[sequence - 1]) {
          throw StateError('Unexpected profile checkpoint');
        }
        // No forced GC or heap snapshots inside the measured interaction run.
        final usage = await rpc.call('getMemoryUsage', {'isolateId': isolate});
        samples.add({
          'sequence': sequence,
          'phase': checkpoint['phase'],
          'heapBytes': usage['heapUsage'],
          'externalBytes': usage['externalUsage'],
          'heapCapacity': usage['heapCapacity'],
        });
        await rpc.call('ext.eng28.checkpoint', {
          'isolateId': isolate,
          'ack': '$sequence',
        });
      }
      if (checkpoint['done'] == true) {
        return {'completed': true, 'error': false, 'samples': samples};
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  } catch (_) {
    // VM errors may contain private local service URLs; never serialize them.
    return {'completed': false, 'error': true, 'samples': samples};
  } finally {
    await rpc?.close();
  }
  return {'completed': false, 'error': true, 'samples': samples};
}

Future<void> main() async {
  final memory = _collectMemory();
  await integrationDriver(
    timeout: const Duration(minutes: 15),
    writeResponseOnFailure: true,
    responseDataCallback: (data) async {
      final evidence = {...?data, 'vmMemory': await memory};
      await writeResponseData(
        evidence,
        destinationDirectory: 'build/eng28/device',
        testOutputFilename:
            'profile-response-${DateTime.now().toUtc().millisecondsSinceEpoch}',
      );
      validateEng28Profile(evidence);
    },
  );
}
