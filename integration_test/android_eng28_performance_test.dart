import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_snapshot.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/history_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/review_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/photo_card.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_execution_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_gateway_provider.dart';
import 'package:gallery_cleaner/features/cleaning/trash_recovery_providers.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_thumbnail_provider.dart';
import 'package:gallery_cleaner/features/gallery/data/thumbnail_loader.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'package:gallery_cleaner/infrastructure/database/snapshot_staging_database.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations_en.dart';

import 'support/eng28_synthetic_gallery.dart';

Map<String, Object> _distribution(List<int> values, double budget) {
  if (values.isEmpty) {
    throw StateError('Performance sample has no observations');
  }
  final ordered = [...values]..sort();
  int percentile(double fraction) =>
      ordered[(ordered.length * fraction).ceil().clamp(1, ordered.length) - 1];
  return {
    'sampleCount': values.length,
    'p50': percentile(.5),
    'p90': percentile(.9),
    'p99': percentile(.99),
    'max': ordered.last,
    'over16667': values.where((value) => value > 16667).length,
    'overDisplayBudget': values.where((value) => value > budget).length,
  };
}

final class _NoTrash implements TrashGateway {
  int calls = 0;
  Never _refuse() {
    calls++;
    throw StateError('Synthetic performance must never call a trash port');
  }

  @override
  Future<TrashCapability> capabilities() async => _refuse();
  @override
  Future<TrashResult> requestTrash({
    required String operationId,
    required List<MediaId> assetIds,
  }) async => _refuse();
  @override
  Future<TrashResult> reconcile({
    required String operationId,
    required List<MediaId> assetIds,
  }) async => _refuse();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.benchmarkLive;
  final report = <String, Object?>{
    'profileMode': kProfileMode,
    'syntheticOnly': true,
    'resultMeasurement': 'NOT RUN: no synthetic terminal result was seeded',
  };
  var nativeBoundaryCalls = 0;
  final trash = _NoTrash();
  tearDownAll(() {
    binding.reportData = {
      ...?binding.reportData,
      'eng28': {
        ...report,
        'nativeBoundaryCalls': nativeBoundaryCalls,
        'trashCalls': trash.calls,
        'widgetResults': binding.results.length,
        'widgetFailures': binding.failureMethodsDetails.length,
      },
    };
  });

  testWidgets('ENG-28 synthetic production UI profile and long swipe session', (
    tester,
  ) async {
    expect(
      kProfileMode,
      isTrue,
      reason: 'Device evidence requires profile mode',
    );
    expect(Platform.isAndroid, isTrue);
    final view = tester.view;
    late final double displayBudget;
    report.addAll({
      'fixtureCount': 300,
      'warmupSwipes': 0,
      'completedSwipes': 0,
      'undoCount': 0,
      'pngTemplateCount': 4,
      'pngTemplateSizes': [192, 384, 768, 1024],
      'pngLargestWidth': 768,
      'pngLargestHeight': 1024,
    });
    // Never replace the viewport, DPR, motion preference or production cache.
    const channels = [
      MethodChannel('com.fluttercandies/photo_manager'),
      MethodChannel('app.gallery/platform.v1'),
      MethodChannel('gallery_cleaner/eng19_fixtures.v1'),
      MethodChannel('gallery_cleaner/eng06_trash.v1'),
    ];
    for (final channel in channels) {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        _,
      ) async {
        nativeBoundaryCalls++;
        throw StateError('Synthetic profile crossed a physical media boundary');
      });
    }

    final phases = <Map<String, Object?>>[];
    final checkpoints = <Map<String, Object?>>[];
    final commits = <int>[];
    final ready = <int>[];
    final undoReady = <int>[];
    final latencies = <String, Object?>{};
    report.addAll({
      'framePhases': phases,
      'checkpoints': checkpoints,
      'latencies': latencies,
    });
    Map<String, Object?> checkpoint = {'sequence': 0, 'done': false};
    Completer<void>? acknowledgement;
    developer.registerExtension('ext.eng28.checkpoint', (
      method,
      parameters,
    ) async {
      if (parameters['ack'] == '${checkpoint['sequence']}' &&
          acknowledgement != null &&
          !acknowledgement!.isCompleted) {
        acknowledgement!.complete();
      }
      return developer.ServiceExtensionResponse.result(jsonEncode(checkpoint));
    });

    Directory? directory;
    AppDatabase? database;
    SnapshotStagingDatabase? staging;
    ProviderContainer? container;
    ThumbnailLoader? observedLoader;
    Eng28SyntheticGallery? gallery;
    final permissions = Eng28SyntheticPermission();
    var cursor = 0;
    var completed = 0;
    var undoCount = 0;
    var completedRun = false;
    String? sessionId;

    Future<void> waitFor(bool Function() condition, String reason) async {
      final watch = Stopwatch()..start();
      while (watch.elapsed < const Duration(seconds: 40)) {
        await tester.pump();
        if (condition()) return;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 12)),
        );
      }
      fail(reason);
    }

    Future<void> waitForRealFrame() async {
      final rendered = await tester.runAsync(
        () => SchedulerBinding.instance.endOfFrame
            .then((_) => true)
            .timeout(const Duration(seconds: 40), onTimeout: () => false),
      );
      expect(
        rendered,
        isTrue,
        reason: 'Device did not render its requested frame',
      );
    }

    // The app explicitly uses English. Looking up these labels must not depend
    // on a Scaffold already being rendered during a route transition.
    final english = GalleryLocalizationsEn();
    GalleryLocalizations strings() => english;
    String path() => container!
        .read(appRouterProvider)
        .routeInformationProvider
        .value
        .uri
        .path;
    Future<void> tap(String label) async {
      final matches = find.text(label);
      await waitFor(() {
        if (matches.evaluate().isEmpty) return false;
        final buttons = find.ancestor(
          of: matches.last,
          matching: find.byWidgetPredicate(
            (widget) => widget is ButtonStyleButton,
          ),
        );
        return buttons.evaluate().isNotEmpty &&
            tester.widget<ButtonStyleButton>(buttons.first).onPressed != null;
      }, 'Production action did not become available');
      final text = matches.last;
      await tester.ensureVisible(text);
      await waitForRealFrame();
      await waitFor(
        () =>
            matches.evaluate().isNotEmpty &&
            matches.last.hitTestable().evaluate().isNotEmpty,
        'Production action did not become visible to hit testing',
      );
      await tester.tap(matches.last);
      await tester.pump();
    }

    Future<void> tapBack() async {
      final buttons = find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == strings().commonBack,
      );
      await waitFor(
        () =>
            buttons.evaluate().isNotEmpty &&
            buttons.last.hitTestable().evaluate().isNotEmpty &&
            tester.widget<IconButton>(buttons.last).onPressed != null,
        'Production Back action did not become available',
      );
      await tester.tap(buttons.last);
      await tester.pump();
    }

    final gesture = find.byKey(const ValueKey('swipe-gesture'));
    Future<void> waitForCursor() => waitFor(
      () =>
          container!
              .read(swipeSnapshotProvider(sessionId!))
              .asData
              ?.value
              ?.position
              .ordinal ==
          cursor,
      'Persisted production cursor did not reach its expected position',
    );
    bool currentImageReady() {
      final snapshot = container!
          .read(swipeSnapshotProvider(sessionId!))
          .asData
          ?.value;
      final photo = snapshot?.photo;
      if (snapshot == null ||
          photo == null ||
          snapshot.position.ordinal != cursor) {
        return false;
      }
      final cards = find.byType(PhotoCard);
      if (cards.evaluate().isEmpty || gesture.evaluate().isEmpty) return false;
      final expectedIdentity = (
        sessionId,
        photo.id,
        snapshot.position.session.revision,
        container.read(galleryPermissionProvider).revision,
      );
      return tester.widget<PhotoCard>(cards.last).identity ==
              expectedIdentity &&
          tester.widget<GestureDetector>(gesture).onHorizontalDragStart != null;
    }

    Future<void> waitForImage() async {
      await waitFor(
        currentImageReady,
        'Decoded production photo did not become actionable',
      );
      await tester.ensureVisible(gesture);
      await waitForRealFrame();
      await waitFor(
        () =>
            gesture.hitTestable().evaluate().isNotEmpty && currentImageReady(),
        'Decoded production photo did not become visible to hit testing',
      );
      observedLoader = container!.read(thumbnailLoaderProvider);
    }

    Future<void> swipe({required bool measured}) async {
      await waitForImage();
      final watch = Stopwatch()..start();
      final width = tester.getSize(gesture).width;
      await tester.timedDrag(
        gesture,
        Offset((cursor.isEven ? -1 : 1) * width * .60, 0),
        const Duration(milliseconds: 180),
      );
      cursor++;
      await waitForCursor();
      if (measured) commits.add(watch.elapsedMicroseconds);
      await waitForImage();
      if (measured) ready.add(watch.elapsedMicroseconds);
    }

    Future<void> undo() async {
      final watch = Stopwatch()..start();
      await tap(strings().swpAction3);
      cursor--;
      await waitForCursor();
      await waitForImage();
      undoReady.add(watch.elapsedMicroseconds);
      undoCount++;
      report['undoCount'] = undoCount;
    }

    Future<void> capture(String phase, Future<void> Function() action) async {
      // Engine timing callbacks can arrive in batches. Flush the preceding
      // phase before attaching, and drain the current phase before detaching.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 2)),
      );
      final timings = <ui.FrameTiming>[];
      void receive(List<ui.FrameTiming> batch) => timings.addAll(batch);
      SchedulerBinding.instance.addTimingsCallback(receive);
      final watch = Stopwatch()..start();
      try {
        await action();
        watch.stop();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1200)),
        );
      } finally {
        SchedulerBinding.instance.removeTimingsCallback(receive);
      }
      expect(
        timings,
        isNotEmpty,
        reason: 'Profile phase must have real frames',
      );
      phases.add({
        'phase': phase,
        'frameCount': timings.length,
        'elapsedUs': watch.elapsedMicroseconds,
        'displayBudgetUs': displayBudget,
        'buildUs': _distribution(
          timings.map((timing) => timing.buildDuration.inMicroseconds).toList(),
          displayBudget,
        ),
        'rasterUs': _distribution(
          timings
              .map((timing) => timing.rasterDuration.inMicroseconds)
              .toList(),
          displayBudget,
        ),
        'totalSpanUs': _distribution(
          timings.map((timing) => timing.totalSpan.inMicroseconds).toList(),
          displayBudget,
        ),
      });
    }

    Future<void> publish(
      String phase, {
      bool done = false,
      bool waitForAck = true,
    }) async {
      final imageCache = PaintingBinding.instance.imageCache;
      acknowledgement = waitForAck ? Completer<void>() : null;
      checkpoint = {
        'sequence': checkpoints.length + 1,
        'phase': phase,
        'encodedBytes': observedLoader?.cachedBytes ?? 0,
        'encodedEntries': observedLoader?.cachedEntries ?? 0,
        'active': observedLoader?.activeCount ?? 0,
        'pending': observedLoader?.pendingCount ?? 0,
        'imageCacheBytes': imageCache.currentSizeBytes,
        'imageCacheEntries': imageCache.currentSize,
        'liveImages': imageCache.liveImageCount,
        'pendingImages': imageCache.pendingImageCount,
        'rssBytes': ProcessInfo.currentRss,
        'peakRssBytes': ProcessInfo.maxRss,
        'done': done,
      };
      checkpoints.add(Map<String, Object?>.from(checkpoint));
      expect(
        observedLoader?.cachedBytes ?? 0,
        lessThanOrEqualTo(4 * 1024 * 1024),
      );
      expect(observedLoader?.cachedEntries ?? 0, lessThanOrEqualTo(48));
      expect(observedLoader?.activeCount ?? 0, lessThanOrEqualTo(2));
      expect(observedLoader?.pendingCount ?? 0, lessThanOrEqualTo(12));
      if (waitForAck) {
        final acknowledged = await tester.runAsync(
          () => acknowledgement!.future
              .then((_) => true)
              .timeout(const Duration(seconds: 45), onTimeout: () => false),
        );
        expect(
          acknowledged,
          isTrue,
          reason: 'Host memory checkpoint ACK timed out',
        );
      }
    }

    try {
      final templates = (await tester.runAsync(
        Eng28SyntheticGallery.createTemplates,
      ))!;
      gallery = Eng28SyntheticGallery(templates);
      directory = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('gallery-eng28-profile-'),
      ))!;
      database = AppDatabase(
        NativeDatabase.createInBackground(
          File('${directory.path}/product.sqlite'),
        ),
      );
      staging = SnapshotStagingDatabase(
        NativeDatabase.createInBackground(
          File('${directory.path}/staging.sqlite'),
        ),
      );
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          snapshotStagingDatabaseProvider.overrideWithValue(staging),
          galleryRepositoryProvider.overrideWithValue(gallery),
          galleryPermissionGatewayProvider.overrideWithValue(permissions),
          trashGatewayProvider.overrideWithValue(trash),
        ],
      );
      final startup = Stopwatch()..start();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const GalleryCleanerApp(locale: Locale('en')),
        ),
      );
      await waitFor(
        () =>
            view.physicalSize.width > 0 &&
            view.physicalSize.height > 0 &&
            view.devicePixelRatio > 0 &&
            view.display.refreshRate > 0,
        'Real device view metrics did not become available',
      );
      final refreshRate = view.display.refreshRate;
      displayBudget = 1000000 / refreshRate;
      report.addAll({
        'refreshRateHz': refreshRate,
        'viewportWidth': view.physicalSize.width / view.devicePixelRatio,
        'viewportHeight': view.physicalSize.height / view.devicePixelRatio,
        'devicePixelRatio': view.devicePixelRatio,
        'disableAnimations':
            binding.platformDispatcher.accessibilityFeatures.disableAnimations,
      });
      expect(view.physicalSize.width, greaterThan(0));
      expect(view.physicalSize.height, greaterThan(0));
      expect(view.devicePixelRatio, greaterThan(0));
      expect(refreshRate, greaterThan(0));
      await waitFor(
        () =>
            path() == '/welcome' &&
            container!.read(galleryPermissionProvider).canRead &&
            container.read(trashRecoveryControllerProvider).checked &&
            !container.read(trashRecoveryControllerProvider).busy,
        'Synthetic app startup did not settle',
      );
      await tap(strings().commonContinue);
      await waitFor(() => path() == '/home', 'Welcome did not admit Home');
      latencies['startupUs'] = startup.elapsedMicroseconds;
      expect(container.read(trashExecutionEnabledProvider), isFalse);
      await tap(strings().homeStart);
      await waitFor(() => path() == '/filter', 'Home did not open Filter');
      await tap(strings().filterShowPhotos);
      final preparation = Stopwatch()..start();
      await tap(strings().commonContinue);
      await waitFor(
        () => path().startsWith('/session/'),
        'Production filter did not persist its synthetic session',
      );
      sessionId = Uri.parse(path()).pathSegments[1];
      await waitForCursor();
      await waitForImage();
      latencies['snapshotPreparationUs'] = preparation.elapsedMicroseconds;

      await capture('warmup', () async {
        for (var index = 0; index < 10; index++) {
          await swipe(measured: false);
          report['warmupSwipes'] = index + 1;
        }
      });
      await publish('warmup');
      var previous = 0;
      for (final boundary in [25, 75, 150]) {
        await capture('swipes_${previous + 1}_$boundary', () async {
          while (completed < boundary) {
            await swipe(measured: true);
            completed++;
            report['completedSwipes'] = completed;
            if (completed % 20 == 0) await undo();
          }
        });
        await publish('swipes_$boundary');
        previous = boundary;
      }

      final navigation = Stopwatch();
      await capture('review_navigation', () async {
        navigation.start();
        await tap(strings().reviewTitle);
        await waitFor(
          () => find.byType(ReviewScreen).evaluate().isNotEmpty,
          'Production swipe did not admit Review',
        );
        await tapBack();
        await waitFor(
          () => path() == '/session/$sessionId',
          'Review did not return to its saved cursor',
        );
        await waitForImage();
        await tap(strings().goHome);
        await waitFor(() => path() == '/home', 'Swipe did not return to Home');
        await tap(strings().homeHistory);
        await waitFor(
          () => find.byType(HistoryScreen).evaluate().isNotEmpty,
          'Production Home did not open read-only History',
        );
        navigation.stop();
      });
      latencies['reviewNavigationUs'] = navigation.elapsedMicroseconds;
      latencies['gestureToCommitUs'] = _distribution(commits, displayBudget);
      latencies['gestureToReadyUs'] = _distribution(ready, displayBudget);
      latencies['undoToReadyUs'] = _distribution(undoReady, displayBudget);
      await publish('after_navigation');
      expect(completed, 150);
      expect(undoCount, 7);
      expect(cursor, 153);
      expect(gallery.maxPageSize, lessThanOrEqualTo(50));
      await tester.runAsync(() async {
        expect(
          (await database!.select(database.sessionItems).get()).length,
          300,
        );
        expect(
          (await database.select(database.decisionEvents).get()).length,
          167,
        );
        expect(await database.select(database.trashOperations).get(), isEmpty);
        expect(await database.select(database.trashItems).get(), isEmpty);
        expect(
          (await database.select(database.cleaningSessions).getSingle()).cursor,
          153,
        );
      });
      report['thumbnailReads'] = gallery.thumbnailReads;
      report['pageReads'] = gallery.pageReads;
      report['permissionMutationCalls'] = permissions.mutationCalls;
      expect(tester.takeException(), isNull);
      completedRun = true;
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      container?.dispose();
      if (staging != null) await tester.runAsync(staging.close);
      if (database != null) await tester.runAsync(database.close);
      gallery?.templates.clear();
      if (directory != null) {
        final name = directory.uri.pathSegments
            .where((part) => part.isNotEmpty)
            .last;
        if (directory.parent.absolute.path !=
                Directory.systemTemp.absolute.path ||
            !name.startsWith('gallery-eng28-profile-')) {
          throw StateError(
            'Refusing performance cleanup outside its generated directory',
          );
        }
        await tester.runAsync(() => directory!.delete(recursive: true));
      }
      try {
        // A partial failed run still exposes its final state to the driver,
        // which rejects incomplete evidence. An ACK timeout must not replace
        // the original widget failure with a second cleanup failure.
        await publish('disposed', done: true, waitForAck: completedRun);
      } finally {
        report['nativeBoundaryCalls'] = nativeBoundaryCalls;
        report['trashCalls'] = trash.calls;
        try {
          expect(nativeBoundaryCalls, 0);
          expect(trash.calls, 0);
          expect(permissions.mutationCalls, 0);
          expect(gallery?.forbiddenPermissionRequests ?? 0, 0);
        } finally {
          for (final channel in channels) {
            binding.defaultBinaryMessenger.setMockMethodCallHandler(
              channel,
              null,
            );
          }
        }
      }
    }
  });
}
