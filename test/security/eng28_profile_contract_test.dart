import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../test_driver/eng28_profile_contract.dart';

Map<String, int> _summary(int samples) => {
  'sampleCount': samples,
  'p50': 1000,
  'p90': 2000,
  'p99': 20000,
  'max': 30000,
  'over16667': 2,
  'overDisplayBudget': 2,
};

Map<String, dynamic> _valid() => {
  'eng28': {
    'profileMode': true,
    'syntheticOnly': true,
    'widgetResults': 1,
    'widgetFailures': 0,
    'nativeBoundaryCalls': 0,
    'trashCalls': 0,
    'fixtureCount': 300,
    'warmupSwipes': 10,
    'completedSwipes': 150,
    'undoCount': 7,
    'permissionMutationCalls': 0,
    'refreshRateHz': 60.0,
    'viewportWidth': 1080.0,
    'viewportHeight': 2400.0,
    'devicePixelRatio': 2.625,
    'disableAnimations': false,
    'latencies': {
      'startupUs': 10000,
      'snapshotPreparationUs': 10000,
      'reviewNavigationUs': 10000,
      'gestureToCommitUs': _summary(150),
      'gestureToReadyUs': _summary(150),
      'undoToReadyUs': _summary(7),
    },
    'framePhases': [
      for (final phase in eng28FramePhases)
        {
          'phase': phase,
          'frameCount': 100,
          'elapsedUs': 100000,
          'displayBudgetUs': 16666.67,
          for (final metric in ['buildUs', 'rasterUs', 'totalSpanUs'])
            metric: _summary(100),
        },
    ],
    'checkpoints': [
      for (var i = 0; i < eng28CheckpointPhases.length; i++)
        {
          'sequence': i + 1,
          'phase': eng28CheckpointPhases[i],
          'encodedBytes': 1000,
          'encodedEntries': 2,
          'active': 0,
          'pending': 0,
          'imageCacheBytes': 10000,
          'imageCacheEntries': 2,
          'liveImages': 1,
          'pendingImages': 0,
          'rssBytes': 100000,
          'peakRssBytes': 120000,
          'done': i == eng28CheckpointPhases.length - 1,
        },
    ],
  },
  'vmMemory': {
    'completed': true,
    'error': false,
    'samples': [
      for (var i = 0; i < eng28CheckpointPhases.length; i++)
        {
          'sequence': i + 1,
          'phase': eng28CheckpointPhases[i],
          'heapBytes': 10000,
          'externalBytes': 20000,
          'heapCapacity': 30000,
        },
    ],
  },
};

void main() {
  test('accepts measured profile evidence even when some frames are slow', () {
    expect(() => validateEng28Profile(_valid()), returnsNormally);
  });

  test('rejects missing report, debug mode and native boundary violations', () {
    expect(() => validateEng28Profile(null), throwsStateError);
    for (final key in [
      'profileMode',
      'syntheticOnly',
      'widgetResults',
      'widgetFailures',
      'nativeBoundaryCalls',
      'trashCalls',
    ]) {
      final data = _valid();
      data['eng28'][key] = key.endsWith('Mode') || key == 'syntheticOnly'
          ? false
          : 4;
      expect(() => validateEng28Profile(data), throwsStateError, reason: key);
    }
  });

  test(
    'rejects incomplete frames, absent decode and malformed distributions',
    () {
      for (final mode in [
        'empty',
        'phase',
        'count',
        'distribution',
        'decode',
      ]) {
        final data = _valid();
        final report = data['eng28'];
        switch (mode) {
          case 'empty':
            report['framePhases'] = [];
          case 'phase':
            report['framePhases'][0]['phase'] = 'unmeasured';
          case 'count':
            report['framePhases'][0]['frameCount'] = 0;
          case 'distribution':
            report['framePhases'][0]['buildUs']['p50'] = 50000;
          case 'decode':
            report['checkpoints'][0]['imageCacheEntries'] = 0;
            report['checkpoints'][0]['liveImages'] = 0;
        }
        expect(
          () => validateEng28Profile(data),
          throwsStateError,
          reason: mode,
        );
      }
    },
  );

  test(
    'rejects missing VM sample, wrong ordering and incomplete handshake',
    () {
      for (final mode in ['missing', 'order', 'error', 'done']) {
        final data = _valid();
        switch (mode) {
          case 'missing':
            data['vmMemory']['samples'].removeLast();
          case 'order':
            data['vmMemory']['samples'][0]['sequence'] = 2;
          case 'error':
            data['vmMemory']['error'] = true;
          case 'done':
            data['eng28']['checkpoints'].last['done'] = false;
        }
        expect(
          () => validateEng28Profile(data),
          throwsStateError,
          reason: mode,
        );
      }
    },
  );

  test('rejects coercion, non-finite measurements and over-budget cache', () {
    for (final mode in [
      'double',
      'bool',
      'nan',
      'bytes',
      'entries',
      'active',
      'pending',
    ]) {
      final data = _valid();
      final point = data['eng28']['checkpoints'][0];
      switch (mode) {
        case 'double':
          point['sequence'] = 1.0;
        case 'bool':
          data['eng28']['widgetResults'] = true;
        case 'nan':
          data['eng28']['refreshRateHz'] = double.nan;
        case 'bytes':
          point['encodedBytes'] = 4 * 1024 * 1024 + 1;
        case 'entries':
          point['encodedEntries'] = 49;
        case 'active':
          point['active'] = 3;
        case 'pending':
          point['pending'] = 13;
      }
      expect(() => validateEng28Profile(data), throwsStateError, reason: mode);
    }
  });

  test('serialized valid evidence retains strict types', () {
    final data = jsonDecode(jsonEncode(_valid())) as Map<String, dynamic>;
    expect(() => validateEng28Profile(data), returnsNormally);
  });

  test('requires measured warmup, navigation and latency sample counts', () {
    for (final mode in [
      'warmup',
      'permission',
      'latencies',
      'navigation',
      'samples',
      'elapsed',
    ]) {
      final data = _valid();
      final report = data['eng28'];
      switch (mode) {
        case 'warmup':
          report['warmupSwipes'] = 0;
        case 'permission':
          report['permissionMutationCalls'] = 1;
        case 'latencies':
          report.remove('latencies');
        case 'navigation':
          report['latencies']['reviewNavigationUs'] = 0;
        case 'samples':
          report['latencies']['gestureToCommitUs']['sampleCount'] = 149;
        case 'elapsed':
          report['framePhases'][0]['elapsedUs'] = 0;
      }
      expect(() => validateEng28Profile(data), throwsStateError, reason: mode);
    }
  });
}
