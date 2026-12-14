const eng28CheckpointPhases = [
  'warmup',
  'swipes_25',
  'swipes_75',
  'swipes_150',
  'after_navigation',
  'disposed',
];

const eng28FramePhases = [
  'warmup',
  'swipes_1_25',
  'swipes_26_75',
  'swipes_76_150',
  'review_navigation',
];

bool _count(Object? value) => value is int && value >= 0;
bool _positive(Object? value) => value is num && value.isFinite && value > 0;

void _distribution(Object? value, int samples) {
  if (value is! Map ||
      value['sampleCount'] is! int ||
      value['sampleCount'] != samples ||
      ![
        'p50',
        'p90',
        'p99',
        'max',
        'over16667',
        'overDisplayBudget',
      ].every((key) => _count(value[key])) ||
      value['p50'] > value['p90'] ||
      value['p90'] > value['p99'] ||
      value['p99'] > value['max'] ||
      value['over16667'] > samples ||
      value['overDisplayBudget'] > samples) {
    throw StateError('ENG-28 distribution is missing or inconsistent');
  }
}

/// Validate evidence, not device speed: a slow valid run remains measurable.
/// Actual profile mode, frame samples and all memory checkpoints are required.
void validateEng28Profile(Map<String, dynamic>? data) {
  final report = data?['eng28'];
  final memory = data?['vmMemory'];
  if (report is! Map ||
      memory is! Map ||
      report['profileMode'] != true ||
      report['syntheticOnly'] != true ||
      report['widgetResults'] != 1 ||
      report['widgetFailures'] != 0 ||
      report['nativeBoundaryCalls'] != 0 ||
      report['trashCalls'] != 0 ||
      report['fixtureCount'] != 300 ||
      report['warmupSwipes'] != 10 ||
      report['completedSwipes'] != 150 ||
      report['undoCount'] != 7 ||
      report['permissionMutationCalls'] != 0 ||
      !_positive(report['refreshRateHz']) ||
      !_positive(report['viewportWidth']) ||
      !_positive(report['viewportHeight']) ||
      !_positive(report['devicePixelRatio']) ||
      report['disableAnimations'] is! bool ||
      memory['completed'] != true ||
      memory['error'] != false) {
    throw StateError('ENG-28 profile evidence is incomplete or failed');
  }
  for (final key in [
    'widgetResults',
    'widgetFailures',
    'nativeBoundaryCalls',
    'trashCalls',
    'fixtureCount',
    'warmupSwipes',
    'completedSwipes',
    'undoCount',
    'permissionMutationCalls',
  ]) {
    if (!_count(report[key])) {
      throw StateError('ENG-28 profile counters are invalid');
    }
  }
  final latencies = report['latencies'];
  if (latencies is! Map ||
      ![
        'startupUs',
        'snapshotPreparationUs',
        'reviewNavigationUs',
      ].every((key) => _count(latencies[key]) && _positive(latencies[key]))) {
    throw StateError('ENG-28 navigation latency evidence is missing');
  }
  _distribution(latencies['gestureToCommitUs'], 150);
  _distribution(latencies['gestureToReadyUs'], 150);
  _distribution(latencies['undoToReadyUs'], 7);
  final frames = report['framePhases'];
  final checkpoints = report['checkpoints'];
  final samples = memory['samples'];
  if (frames is! List ||
      frames.length != eng28FramePhases.length ||
      checkpoints is! List ||
      checkpoints.length != eng28CheckpointPhases.length ||
      samples is! List ||
      samples.length != eng28CheckpointPhases.length) {
    throw StateError('ENG-28 profile phases are incomplete');
  }
  for (var i = 0; i < frames.length; i++) {
    final frame = frames[i];
    if (frame is! Map ||
        frame['phase'] != eng28FramePhases[i] ||
        frame['frameCount'] is! int ||
        (frame['frameCount'] as int) < 1 ||
        !_count(frame['elapsedUs']) ||
        !_positive(frame['elapsedUs']) ||
        !_positive(frame['displayBudgetUs'])) {
      throw StateError('ENG-28 frame samples are invalid');
    }
    for (final metric in ['buildUs', 'rasterUs', 'totalSpanUs']) {
      _distribution(frame[metric], frame['frameCount'] as int);
    }
  }
  for (var i = 0; i < checkpoints.length; i++) {
    final checkpoint = checkpoints[i];
    final sample = samples[i];
    if (checkpoint is! Map ||
        sample is! Map ||
        !_count(checkpoint['sequence']) ||
        !_count(sample['sequence']) ||
        checkpoint['sequence'] != i + 1 ||
        checkpoint['phase'] != eng28CheckpointPhases[i] ||
        sample['sequence'] != i + 1 ||
        sample['phase'] != eng28CheckpointPhases[i] ||
        checkpoint['done'] != (i == checkpoints.length - 1) ||
        ![
          'encodedBytes',
          'encodedEntries',
          'active',
          'pending',
          'imageCacheBytes',
          'imageCacheEntries',
          'liveImages',
          'pendingImages',
          'rssBytes',
          'peakRssBytes',
        ].every((key) => _count(checkpoint[key])) ||
        ![
          'heapBytes',
          'externalBytes',
          'heapCapacity',
        ].every((key) => _count(sample[key]))) {
      throw StateError('ENG-28 memory samples are invalid');
    }
    if (checkpoint['encodedBytes'] > 4 * 1024 * 1024 ||
        checkpoint['encodedEntries'] > 48 ||
        checkpoint['active'] > 2 ||
        checkpoint['pending'] > 12) {
      throw StateError('ENG-28 encoded cache budget exceeded');
    }
  }
  if (checkpoints.first['encodedEntries'] == 0 ||
      (checkpoints.first['imageCacheEntries'] == 0 &&
          checkpoints.first['liveImages'] == 0)) {
    throw StateError('ENG-28 decoded preview evidence is missing');
  }
}
