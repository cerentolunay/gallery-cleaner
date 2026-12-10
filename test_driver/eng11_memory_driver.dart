import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

/// Host-side VM client: only aggregate synthetic-data counters are reported.
final class _MemorySampler {
  _MemorySampler(this.socket) {
    subscription = socket.listen((dynamic event) {
      final message = jsonDecode(event as String) as Map<String, dynamic>;
      final completion = _pending.remove(message['id']);
      if (completion == null) return;
      if (message['error'] != null) {
        completion.completeError(StateError('Memory service request failed'));
      } else {
        completion.complete(message['result'] as Map<String, dynamic>);
      }
    });
  }
  final WebSocket socket;
  late final StreamSubscription<dynamic> subscription;
  final _pending = <int, Completer<Map<String, dynamic>>>{};
  var sequence = 0;
  Future<Map<String, dynamic>> call(
    String method,
    Map<String, Object?> params,
  ) {
    final id = ++sequence;
    final completion = Completer<Map<String, dynamic>>();
    _pending[id] = completion;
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

  Future<Map<String, Object?>> sample(
    String isolate,
    Map<String, dynamic> checkpoint,
  ) async {
    final allocation = await call('getAllocationProfile', {
      'isolateId': isolate,
      'gc': true,
    });
    final usage = await call('getMemoryUsage', {'isolateId': isolate});
    final media = (allocation['members'] as List)
        .cast<Map<String, dynamic>>()
        .where((row) => (row['class'] as Map)['name'] == 'MediaRef')
        .firstOrNull;
    return {
      ...checkpoint,
      'heapBytes': usage['heapUsage'],
      'externalBytes': usage['externalUsage'],
      'heapCapacity': usage['heapCapacity'],
      'mediaRefInstances': media?['instancesCurrent'],
    };
  }

  Future<void> close() async {
    await subscription.cancel();
    await socket.close();
  }
}

Future<List<Map<String, Object?>>> collectMemory() async {
  final endpoint = Uri.parse(Platform.environment['VM_SERVICE_URL']!);
  final websocket = endpoint.scheme == 'ws'
      ? endpoint
      : endpoint.replace(
          scheme: endpoint.scheme == 'https' ? 'wss' : 'ws',
          path:
              '${endpoint.path.endsWith('/') ? endpoint.path : '${endpoint.path}/'}ws',
        );
  final sampler = _MemorySampler(await WebSocket.connect(websocket.toString()));
  try {
    final vm = await sampler.call('getVM', {});
    final isolates = (vm['isolates'] as List).cast<Map<String, dynamic>>();
    final isolate =
        isolates.firstWhere(
              (row) => row['name'] == 'main',
              orElse: () => isolates.first,
            )['id']
            as String;
    final samples = <Map<String, Object?>>[];
    final seen = <int>{};
    final timeout = Stopwatch()..start();
    while (timeout.elapsed < const Duration(minutes: 3)) {
      Map<String, dynamic> checkpoint;
      try {
        checkpoint = await sampler.call('ext.eng11.memoryCheckpoint', {
          'isolateId': isolate,
        });
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        continue;
      }
      final loaded = checkpoint['loaded'] as int? ?? 0;
      if (loaded > 0 && seen.add(loaded)) {
        samples.add(await sampler.sample(isolate, checkpoint));
        await sampler.call('ext.eng11.memoryCheckpoint', {
          'isolateId': isolate,
          'ack': '$loaded',
        });
      }
      if (checkpoint['done'] == true) return samples;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    throw StateError('Memory checkpoint timeout');
  } finally {
    await sampler.close();
  }
}

Future<void> main() async {
  final memory = collectMemory();
  await integrationDriver(
    writeResponseOnFailure: true,
    responseDataCallback: (data) async {
      final samples = await memory;
      await writeResponseData(
        {'target': data, 'vmSamples': samples},
        testOutputFilename: 'eng11_memory_summary',
        destinationDirectory: 'build',
      );
    },
  );
}
