import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/history_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/result_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/review_screen.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_execution_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_gateway_provider.dart';
import 'package:gallery_cleaner/features/cleaning/trash_recovery_providers.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/settings/data/drift_preferences_repository.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import '../features/cleaning/support/swipe_fixture.dart';
import '../features/gallery/support/fake_gallery_permission_gateway.dart';

Future<void> _until(
  WidgetTester tester,
  bool Function() ready,
  String reason,
) async {
  for (var attempt = 0; attempt < 500; attempt++) {
    await tester.pump();
    if (ready()) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  }
  fail(reason);
}

/// Three generated PNG references. Only the gallery/native/permission boundaries
/// are fake; routes, controller use cases, transactions and journal are real.
final class _FixtureGallery implements GalleryRepository {
  _FixtureGallery(this.preview);
  final Uint8List preview;
  int resolves = 0, thumbnails = 0, forbiddenPermissionRequests = 0;
  final unavailable = <MediaId>{};
  final photos = List<MediaRef>.generate(
    3,
    (index) => MediaRef(
      id: MediaId(
        platform: MediaPlatform.android,
        nativeId: '${900001 + index}',
        volume: 'external',
      ),
      capturedAt: DateTime.utc(
        2026,
        12,
        10,
        12,
      ).subtract(Duration(seconds: index)),
      width: 16,
      height: 24,
      bytes: (index + 1) * 1024,
      isFavorite: false,
    ),
  );

  @override
  Future<Result<PermissionState>> permission() async =>
      const Success(PermissionState.authorized);
  @override
  Future<Result<PermissionState>> requestPermission() async {
    forbiddenPermissionRequests++;
    throw StateError(
      'Permission requests belong to the explicit permission port',
    );
  }

  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() async => const Success([
    GalleryAlbum(id: 'generated-fixtures', name: 'Generated fixtures'),
  ]);
  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) async {
    final matching =
        filter.albumId == null || filter.albumId == 'generated-fixtures'
        ? photos
              .where((photo) => filter.matchesCaptureTime(photo.capturedAt))
              .toList()
        : <MediaRef>[];
    final start = cursor == null
        ? 0
        : matching.indexWhere((photo) => photo.id == cursor) + 1;
    if (limit < 1 || (cursor != null && start == 0)) {
      return const Failed(Failure.invalidCursor);
    }
    final end = (start + limit).clamp(0, matching.length);
    return Success(
      AssetPage(
        items: matching.sublist(start, end),
        nextCursor: end < matching.length ? matching[end - 1].id : null,
      ),
    );
  }

  @override
  Future<Result<MediaRef?>> resolve(MediaId id) async {
    resolves++;
    if (unavailable.contains(id)) return const Success(null);
    return Success(photos.where((photo) => photo.id == id).firstOrNull);
  }

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) async {
    thumbnails++;
    return Success(unavailable.contains(id) ? null : preview);
  }

  @override
  Stream<void> observeChanges() => const Stream.empty();
}

typedef _Call = ({String operationId, List<MediaId> media});

final class _FixtureTrashGateway implements TrashGateway {
  bool unknownRequest = false, settle = false;
  int capabilitiesCalls = 0;
  final requests = <_Call>[], reconciles = <_Call>[];
  Future<void> Function(String)? beforeRequest;
  @override
  Future<TrashCapability> capabilities() async {
    capabilitiesCalls++;
    return TrashCapability.supported;
  }

  @override
  Future<TrashResult> requestTrash({
    required String operationId,
    required List<MediaId> assetIds,
  }) async {
    requests.add((
      operationId: operationId,
      media: List.unmodifiable(assetIds),
    ));
    await beforeRequest?.call(operationId);
    return TrashResult(
      operationId: operationId,
      items: {
        for (var index = 0; index < assetIds.length; index++)
          assetIds[index]: unknownRequest
              ? const TrashItemOutcome(
                  TrashItemStatus.unknown,
                  errorCode: TrashErrorCode.unknown,
                )
              : TrashItemOutcome(
                  index == 0
                      ? TrashItemStatus.success
                      : TrashItemStatus.cancelled,
                ),
      },
    );
  }

  @override
  Future<TrashResult> reconcile({
    required String operationId,
    required List<MediaId> assetIds,
  }) async {
    reconciles.add((
      operationId: operationId,
      media: List.unmodifiable(assetIds),
    ));
    return TrashResult(
      operationId: operationId,
      items: {
        for (final id in assetIds)
          id: settle
              ? const TrashItemOutcome(TrashItemStatus.success)
              : const TrashItemOutcome(
                  TrashItemStatus.unknown,
                  errorCode: TrashErrorCode.unknown,
                ),
      },
    );
  }
}

final class _MvpApp {
  _MvpApp(this.directory, Uint8List png) : gallery = _FixtureGallery(png);
  static const _physicalChannels = [
    MethodChannel('app.gallery/platform.v1'),
    MethodChannel('com.fluttercandies/photo_manager'),
  ];
  final Directory directory;
  final _FixtureGallery gallery;
  final permissions = FakeGalleryPermissionGateway();
  final trash = _FixtureTrashGateway();
  ProviderContainer? _scope;
  AppDatabase? _database;
  int unexpectedNativeCalls = 0;
  ProviderContainer get scope => _scope!;
  AppDatabase get database => _database!;
  String get path => scope.read(appRouterProvider).state.uri.path;
  GalleryLocalizations strings(WidgetTester tester) =>
      GalleryLocalizations.of(tester.element(find.byType(Scaffold).last));

  Future<void> open(
    WidgetTester tester, {
    bool enableSyntheticTrash = true,
  }) async {
    _database = AppDatabase(
      NativeDatabase(File('${directory.path}/mvp.sqlite')),
    );
    trash.beforeRequest = (id) async {
      final operations = await database.select(database.trashOperations).get();
      final batch = operations.singleWhere((row) => row.id == id);
      expect(
        batch.state,
        'REQUESTED',
        reason: 'Durable claim precedes the native boundary',
      );
      expect(batch.finishedAt, isNull);
      expect(
        operations.singleWhere((row) => !row.id.contains('.b')).state,
        'REQUESTED',
      );
      expect(
        (await database.select(database.cleaningSessions).getSingle()).status,
        'executing',
      );
    };
    _scope = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        snapshotExecutorFactoryProvider.overrideWithValue(
          NativeDatabase.memory,
        ),
        galleryRepositoryProvider.overrideWithValue(gallery),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        trashGatewayProvider.overrideWithValue(trash),
        // Only this isolated synthetic workflow can cross the production gate.
        // Omitting the override exercises the real, closed production default.
        if (enableSyntheticTrash)
          trashExecutionEnabledProvider.overrideWithValue(true),
      ],
    );
    for (final channel in _physicalChannels) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        _,
      ) async {
        unexpectedNativeCalls++;
        throw StateError(
          'Synthetic E2E must never reach physical media or trash APIs',
        );
      });
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: const GalleryCleanerApp(locale: Locale('en')),
      ),
    );
    await _until(
      tester,
      () =>
          path != '/launch' &&
          scope.read(trashRecoveryControllerProvider).checked &&
          !scope.read(trashRecoveryControllerProvider).busy,
      'Real app startup/recovery did not settle',
    );
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label).last;
    await _until(tester, () {
      if (target.evaluate().isEmpty) return false;
      final buttons = find.ancestor(
        of: target,
        matching: find.byWidgetPredicate(
          (widget) => widget is ButtonStyleButton,
        ),
      );
      return buttons.evaluate().isNotEmpty &&
          tester.widget<ButtonStyleButton>(buttons.first).onPressed != null;
    }, 'The expected application action did not become available');
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pump();
  }

  Future<String> reachReview(WidgetTester tester) async {
    expect(path, '/welcome');
    expect(permissions.requestCalls, 0);
    await tap(tester, strings(tester).welcomeSkip);
    await _until(
      tester,
      () => path == '/permission',
      'Welcome did not reach permission',
    );
    permissions.access = accessFor(PermissionState.authorized);
    await tap(tester, strings(tester).permissionAction);
    await _until(
      tester,
      () => path == '/home',
      'Explicit permission did not reach Home',
    );
    expect(permissions.requestCalls, 1);
    expect(trash.requests, isEmpty);
    await tap(tester, strings(tester).homeStart);
    await _until(
      tester,
      () => path == '/filter',
      'Home did not open the real filter',
    );
    await tap(tester, strings(tester).filterShowPhotos);
    await tap(tester, strings(tester).commonContinue);
    await _until(
      tester,
      () => path.startsWith('/session/') && !path.endsWith('/review'),
      'Filter did not create a durable session',
    );
    final id = Uri.parse(path).pathSegments[1];
    await _until(
      tester,
      () => photoDecisionReady(tester),
      'Photo did not become ready',
    );
    await swipePhoto(tester);
    await _until(
      tester,
      () => find.text('2/3').evaluate().isNotEmpty,
      'Keep did not advance',
    );
    final undo = find.widgetWithIcon(IconButton, Icons.undo);
    await _until(
      tester,
      () =>
          undo.evaluate().isNotEmpty &&
          tester.widget<IconButton>(undo).onPressed != null,
      'Undo did not become ready',
    );
    await tester.tap(undo);
    await _until(
      tester,
      () => find.text('1/3').evaluate().isNotEmpty,
      'Undo did not restore the first position',
    );
    final card = find.byKey(const ValueKey('swipe-gesture'));
    for (final (dy, next) in [(-40.0, 2), (65.0, 3)]) {
      await _until(
        tester,
        () => photoDecisionReady(tester, right: false),
        'Photo card did not become interactive',
      );
      await tester.ensureVisible(card);
      await tester.timedDrag(
        card,
        Offset(-285, dy),
        const Duration(milliseconds: 500),
      );
      await _until(
        tester,
        () => find.text('$next/3').evaluate().isNotEmpty,
        'Candidate swipe did not advance to the next photo',
      );
    }
    await _until(
      tester,
      () => photoDecisionReady(tester),
      'Photo did not become ready',
    );
    await swipePhoto(tester);
    await _until(
      tester,
      () => find.byType(ReviewScreen).evaluate().isNotEmpty,
      'Last photo did not automatically open Review',
    );
    expect(trash.requests, isEmpty);
    return id;
  }

  Future<void> confirm(WidgetTester tester) async {
    await tap(tester, strings(tester).reviewPrepare);
    await _until(
      tester,
      () => find.byType(AlertDialog).evaluate().isNotEmpty,
      'App confirmation was not shown',
    );
    await tap(tester, strings(tester).reviewSystemAction);
    await _until(
      tester,
      () =>
          !scope.read(swipeControllerProvider).busy &&
          scope.read(swipeControllerProvider).trashReport != null,
      'Operation did not persist its outcome',
    );
  }

  Future<void> closeScope(WidgetTester tester) async {
    if (_scope == null) return;
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    _scope!.dispose();
    _scope = null;
    final previous = _database!;
    _database = null;
    await tester.runAsync(previous.close);
  }

  Future<void> close(WidgetTester tester) async {
    await closeScope(tester);
    expect(unexpectedNativeCalls, 0);
    expect(gallery.forbiddenPermissionRequests, 0);
    expect(permissions.settingsCalls, 0);
    expect(permissions.manageCalls, 0);
    for (final channel in _physicalChannels) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
    }
    final name = directory.uri.pathSegments
        .where((part) => part.isNotEmpty)
        .last;
    if (directory.parent.absolute.path != Directory.systemTemp.absolute.path ||
        !name.startsWith('gallery-mvp-e2e-')) {
      throw StateError(
        'Refusing fixture cleanup outside its generated temp directory',
      );
    }
    await tester.runAsync(() => directory.delete(recursive: true));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Uint8List png;
  setUpAll(() async => png = await swipeFixture(Colors.blue));

  Future<_MvpApp> fixture(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final directory = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('gallery-mvp-e2e-'),
    ))!;
    return _MvpApp(directory, png);
  }

  testWidgets(
    'synthetic MVP follows welcome permission filter swipe undo app cancel partial result and history',
    (tester) async {
      final app = await fixture(tester);
      try {
        await app.open(tester);
        final id = await app.reachReview(tester);
        final events = (await tester.runAsync(
          () => app.database.select(app.database.decisionEvents).get(),
        ))!;
        expect(events, hasLength(5));
        expect(
          (await tester.runAsync(
            () => app.database.select(app.database.sessionItems).get(),
          ))!.where((row) => row.decision == 'candidate'),
          hasLength(2),
        );
        await app.tap(tester, app.strings(tester).reviewPrepare);
        await _until(
          tester,
          () => find.byType(AlertDialog).evaluate().isNotEmpty,
          'App review dialog missing',
        );
        await app.tap(tester, app.strings(tester).commonCancel);
        await _until(
          tester,
          () => find.byType(AlertDialog).evaluate().isEmpty,
          'Cancelled app dialog stayed open',
        );
        expect(app.trash.requests, isEmpty);
        expect(app.trash.capabilitiesCalls, 0);
        expect(
          await tester.runAsync(
            () => app.database.select(app.database.trashOperations).get(),
          ),
          isEmpty,
        );
        await app.confirm(tester);
        expect(app.trash.requests, hasLength(1));
        expect(app.trash.requests.single.media, hasLength(2));
        expect(app.trash.reconciles, isEmpty);
        final session = (await tester.runAsync(
          () => app.database.select(app.database.cleaningSessions).getSingle(),
        ))!;
        expect(session.status, 'partial');
        expect(
          (await tester.runAsync(
            () => app.database.select(app.database.trashItems).get(),
          ))!.map((row) => row.status),
          unorderedEquals(['success', 'cancelled']),
        );
        await tester.tap(find.byTooltip(app.strings(tester).commonBack));
        await _until(
          tester,
          () => find.byType(ResultScreen).evaluate().isNotEmpty,
          'Finished Review did not admit its persisted Result',
        );
        await _until(
          tester,
          () => find
              .byWidgetPredicate(
                (widget) =>
                    widget is Semantics &&
                    widget.properties.label ==
                        app.strings(tester).trashCounts(1, 1, 0, 0, 0),
              )
              .evaluate()
              .isNotEmpty,
          'Result did not show exact partial counts',
        );
        final reads = app.gallery.resolves, thumbnails = app.gallery.thumbnails;
        await app.tap(tester, app.strings(tester).homeHistory);
        await _until(
          tester,
          () => find.byType(HistoryScreen).evaluate().isNotEmpty,
          'Result did not open History',
        );
        await app.tap(tester, app.strings(tester).homeViewSession);
        await _until(
          tester,
          () => app.path == '/session/$id/result',
          'History did not open read-only detail',
        );
        expect(app.trash.requests, hasLength(1));
        expect(app.gallery.resolves, reads);
        expect(app.gallery.thumbnails, thumbnails);
        for (final photo in app.gallery.photos) {
          expect(find.textContaining(photo.id.nativeId), findsNothing);
        }
        expect(tester.takeException(), isNull);
      } finally {
        await app.close(tester);
      }
    },
  );

  testWidgets(
    'UNKNOWN survives a fresh app and SQLite reopen; manual reconciliation never resends',
    (tester) async {
      final app = (await fixture(tester))..trash.unknownRequest = true;
      try {
        await app.open(tester);
        final id = await app.reachReview(tester);
        await app.confirm(tester);
        expect(app.scope.read(trashRecoveryControllerProvider).blocked, isTrue);
        expect(app.trash.requests, hasLength(1));
        final original = app.trash.requests.single;
        expect(
          (await tester.runAsync(
            () =>
                app.database.select(app.database.cleaningSessions).getSingle(),
          ))!.status,
          'recoveryRequired',
        );
        expect(
          (await tester.runAsync(
                () => app.database.select(app.database.settings).get(),
              ))!
              .singleWhere(
                (row) => row.key == DriftPreferencesRepository.welcomeKey,
              )
              .value,
          'true',
        );
        await app.closeScope(tester);
        await app.open(tester);
        await _until(
          tester,
          () =>
              app.path == '/session/$id/result' &&
              app.scope.read(trashRecoveryControllerProvider).blocked &&
              app.trash.reconciles.isNotEmpty,
          'Cold startup did not preserve the unresolved operation',
        );
        expect(
          app.permissions.requestCalls,
          1,
          reason: 'Reopening checks existing permission without a new request',
        );
        expect(app.trash.requests, hasLength(1));
        expect(
          app.trash.reconciles.every(
            (call) =>
                call.operationId == original.operationId &&
                call.media.length == original.media.length &&
                call.media.every(original.media.contains),
          ),
          isTrue,
        );
        await _until(
          tester,
          () => find
              .text(app.strings(tester).recoveryPending)
              .evaluate()
              .isNotEmpty,
          'Unknown result explanation missing',
        );
        app.trash.settle = true;
        await app.tap(tester, app.strings(tester).recoveryCheckStatus);
        await _until(
          tester,
          () =>
              app.scope.read(trashRecoveryControllerProvider).checked &&
              !app.scope.read(trashRecoveryControllerProvider).busy &&
              !app.scope.read(trashRecoveryControllerProvider).blocked,
          'Manual read-only reconciliation did not settle verified receipts',
        );
        expect(app.trash.requests, hasLength(1));
        expect(app.trash.reconciles.length, greaterThanOrEqualTo(2));
        expect(
          (await tester.runAsync(
            () =>
                app.database.select(app.database.cleaningSessions).getSingle(),
          ))!.status,
          'completed',
        );
        expect(
          (await tester.runAsync(
            () => app.database.select(app.database.trashItems).get(),
          ))!.every((row) => row.status == 'success' && row.verifiedAt != null),
          isTrue,
        );
        expect(
          (await tester.runAsync(
            () => app.database.select(app.database.trashOperations).get(),
          ))!.every((row) => row.finishedAt != null),
          isTrue,
        );
        expect(
          (await tester.runAsync(
            () => app.database.select(app.database.decisionEvents).get(),
          ))!,
          hasLength(5),
        );
        expect(tester.takeException(), isNull);
      } finally {
        await app.close(tester);
      }
    },
  );

  testWidgets(
    'the closed production gate saves review for later without a dead-end confirmation',
    (tester) async {
      final app = await fixture(tester);
      try {
        await app.open(tester, enableSyntheticTrash: false);
        final id = await app.reachReview(tester);
        expect(app.scope.read(trashExecutionEnabledProvider), isFalse);
        final before = (await tester.runAsync(
          () => app.database.select(app.database.cleaningSessions).getSingle(),
        ))!;
        final candidateIds =
            (await tester.runAsync(
                  () => app.database.select(app.database.sessionItems).get(),
                ))!
                .where((row) => row.decision == 'candidate')
                .map((row) => row.mediaId)
                .toSet();
        expect(
          find.text(app.strings(tester).reviewNativeUnavailable),
          findsOneWidget,
        );
        expect(find.text(app.strings(tester).reviewPrepare), findsNothing);
        expect(find.text(app.strings(tester).reviewSystemAction), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        await app.tap(tester, app.strings(tester).reviewSaveExit);
        await _until(
          tester,
          () => app.path == '/home',
          'Save and exit did not return to Home',
        );
        expect(app.trash.capabilitiesCalls, 0);
        expect(app.trash.requests, isEmpty);
        expect(app.trash.reconciles, isEmpty);
        expect(app.permissions.requestCalls, 1);
        await tester.runAsync(() async {
          expect(
            await app.database.select(app.database.trashOperations).get(),
            isEmpty,
          );
          expect(
            await app.database.select(app.database.trashItems).get(),
            isEmpty,
          );
          expect(
            (await app.database.select(app.database.decisionEvents).get())
                .length,
            5,
          );
          final after = await app.database
              .select(app.database.cleaningSessions)
              .getSingle();
          expect(after.status, 'review');
          expect(after.cursor, before.cursor);
          expect(after.revision, before.revision);
          expect(
            (await app.database.select(app.database.sessionItems).get())
                .where((row) => row.decision == 'candidate')
                .map((row) => row.mediaId)
                .toSet(),
            candidateIds,
          );
        });
        await app.tap(tester, app.strings(tester).sessionResume);
        await _until(
          tester,
          () => app.path == '/session/$id/review',
          'Saved review did not resume',
        );
        expect(find.byType(ReviewScreen), findsOneWidget);
        expect(find.text(app.strings(tester).reviewPrepare), findsNothing);
        expect(app.trash.requests, isEmpty);
        expect(tester.takeException(), isNull);
      } finally {
        await app.close(tester);
      }
    },
  );

  testWidgets(
    'UNKNOWN reopened without permission stays pending until read-only regrant recovery',
    (tester) async {
      final app = (await fixture(tester))..trash.unknownRequest = true;
      try {
        await app.open(tester);
        final id = await app.reachReview(tester);
        await app.confirm(tester);
        expect(app.trash.requests, hasLength(1));
        final original = app.trash.requests.single;
        final journalIds = (await tester.runAsync(
          () => app.database.select(app.database.trashOperations).get(),
        ))!.map((row) => row.id).toSet();
        final receiptKeys = (await tester.runAsync(
          () => app.database.select(app.database.trashItems).get(),
        ))!.map((row) => (row.operationId, row.mediaId)).toSet();
        expect(journalIds, hasLength(2));
        expect(receiptKeys, hasLength(2));
        final capabilities = app.trash.capabilitiesCalls;
        final resolves = app.gallery.resolves;
        final thumbnails = app.gallery.thumbnails;

        Future<void> expectPendingJournal() async {
          expect(
            app.scope.read(trashRecoveryControllerProvider).blocked,
            isTrue,
          );
          expect(app.trash.requests, hasLength(1));
          expect(app.trash.capabilitiesCalls, capabilities);
          expect(app.trash.reconciles, isEmpty);
          expect(app.permissions.requestCalls, 1);
          expect(app.gallery.resolves, resolves);
          expect(app.gallery.thumbnails, thumbnails);
          await tester.runAsync(() async {
            final operations = await app.database
                .select(app.database.trashOperations)
                .get();
            expect(operations.length, journalIds.length);
            expect(
              operations.every(
                (row) =>
                    journalIds.contains(row.id) &&
                    row.state == 'UNKNOWN' &&
                    row.finishedAt == null,
              ),
              isTrue,
            );
            final items = await app.database
                .select(app.database.trashItems)
                .get();
            expect(items.length, receiptKeys.length);
            expect(
              items.every(
                (row) =>
                    receiptKeys.contains((row.operationId, row.mediaId)) &&
                    row.status == 'unknown' &&
                    row.verifiedAt == null,
              ),
              isTrue,
            );
            expect(
              (await app.database
                      .select(app.database.cleaningSessions)
                      .getSingle())
                  .status,
              'recoveryRequired',
            );
            expect(
              (await app.database.select(app.database.decisionEvents).get())
                  .length,
              5,
            );
          });
        }

        await app.closeScope(tester);
        app.permissions.access = accessFor(PermissionState.denied);
        // Recovery must work independently of the closed production gate.
        await app.open(tester, enableSyntheticTrash: false);
        await _until(
          tester,
          () =>
              app.path == '/session/$id/result' &&
              find
                  .text(app.strings(tester).recoveryPending)
                  .evaluate()
                  .isNotEmpty,
          'Denied cold start did not expose the persisted read-only result',
        );
        expect(app.scope.read(galleryPermissionProvider).canRead, isFalse);
        expect(app.scope.read(trashExecutionEnabledProvider), isFalse);
        await expectPendingJournal();
        await app.tap(tester, app.strings(tester).goHome);
        await _until(
          tester,
          () =>
              app.path == '/permission' &&
              find
                  .text(app.strings(tester).recoveryCheckStatus)
                  .evaluate()
                  .isNotEmpty,
          'Permission route did not preserve the recovery action',
        );
        expect(find.text(app.strings(tester).recoveryPending), findsOneWidget);
        await app.tap(tester, app.strings(tester).recoveryCheckStatus);
        await _until(
          tester,
          () => !app.scope.read(trashRecoveryControllerProvider).busy,
          'Denied read-only recovery did not finish its status check',
        );
        await expectPendingJournal();

        app.permissions.access = accessFor(PermissionState.authorized);
        await app.tap(tester, app.strings(tester).permissionRefresh);
        await _until(
          tester,
          () =>
              app.path == '/home' &&
              app.scope.read(galleryPermissionProvider).canRead,
          'Refreshing the regranted permission did not admit Home',
        );
        await expectPendingJournal();
        app.trash.settle = true;
        await app.tap(tester, app.strings(tester).recoveryCheckStatus);
        await _until(
          tester,
          () =>
              !app.scope.read(trashRecoveryControllerProvider).busy &&
              !app.scope.read(trashRecoveryControllerProvider).blocked,
          'Regranted read-only recovery did not settle verified receipts',
        );
        expect(app.trash.requests, hasLength(1));
        expect(app.permissions.requestCalls, 1);
        expect(app.trash.reconciles, hasLength(1));
        expect(
          app.trash.reconciles.every(
            (call) =>
                call.operationId == original.operationId &&
                call.media.length == original.media.length &&
                call.media.every(original.media.contains),
          ),
          isTrue,
        );
        expect(app.gallery.resolves, resolves);
        expect(app.gallery.thumbnails, thumbnails);
        expect(app.scope.read(trashExecutionEnabledProvider), isFalse);
        expect(app.scope.read(trashWorkLockProvider).busy, isFalse);
        await tester.runAsync(() async {
          final operations = await app.database
              .select(app.database.trashOperations)
              .get();
          expect(operations.length, journalIds.length);
          expect(
            operations.every(
              (row) => journalIds.contains(row.id) && row.finishedAt != null,
            ),
            isTrue,
          );
          final items = await app.database
              .select(app.database.trashItems)
              .get();
          expect(items.length, receiptKeys.length);
          expect(
            items.every(
              (row) =>
                  receiptKeys.contains((row.operationId, row.mediaId)) &&
                  row.status == 'success' &&
                  row.verifiedAt != null,
            ),
            isTrue,
          );
          expect(
            (await app.database
                    .select(app.database.cleaningSessions)
                    .getSingle())
                .status,
            'completed',
          );
          expect(
            (await app.database.select(app.database.decisionEvents).get())
                .length,
            5,
          );
        });
        expect(tester.takeException(), isNull);
      } finally {
        await app.close(tester);
      }
    },
  );

  testWidgets(
    'a fixture removed after app preview rejects the full selection before journaling',
    (tester) async {
      final app = await fixture(tester);
      try {
        await app.open(tester);
        final id = await app.reachReview(tester);
        await app.tap(tester, app.strings(tester).reviewPrepare);
        await _until(
          tester,
          () => find.byType(AlertDialog).evaluate().isNotEmpty,
          'App preview did not freeze the candidate selection',
        );
        final action = find.widgetWithText(
          FilledButton,
          app.strings(tester).reviewSystemAction,
        );
        expect(tester.widget<FilledButton>(action).onPressed, isNotNull);
        app.gallery.unavailable.add(app.gallery.photos.first.id);
        await app.tap(tester, app.strings(tester).reviewSystemAction);
        await _until(
          tester,
          () =>
              !app.scope.read(swipeControllerProvider).busy &&
              app.scope.read(swipeControllerProvider).failure ==
                  Failure.galleryUnavailable,
          'Fresh missing media did not reject the app-confirmed selection',
        );
        expect(find.byType(AlertDialog), findsNothing);
        expect(app.scope.read(swipeControllerProvider).trashReport, isNull);
        expect(
          app.scope.read(trashRecoveryControllerProvider).blocked,
          isFalse,
        );
        expect(app.trash.capabilitiesCalls, 1);
        expect(app.trash.requests, isEmpty);
        expect(app.trash.reconciles, isEmpty);
        expect(app.permissions.requestCalls, 1);
        await tester.runAsync(() async {
          expect(
            await app.database.select(app.database.trashOperations).get(),
            isEmpty,
          );
          expect(
            await app.database.select(app.database.trashItems).get(),
            isEmpty,
          );
          expect(
            (await app.database.select(app.database.decisionEvents).get())
                .length,
            5,
          );
          expect(
            (await app.database.select(app.database.sessionItems).get())
                .where((row) => row.decision == 'candidate')
                .length,
            2,
          );
          expect(
            (await app.database
                    .select(app.database.cleaningSessions)
                    .getSingle())
                .status,
            'review',
          );
        });
        // Reopen the saved review from Home before touching its local decisions.
        app.gallery.unavailable.clear();
        await tester.tap(find.byTooltip(app.strings(tester).commonBack));
        await _until(tester, () => app.path == '/home', 'Review did not exit');
        final l10n = app.strings(tester);
        await app.tap(tester, l10n.sessionResume);
        await _until(
          tester,
          () => app.path.endsWith('/review'),
          'Review did not resume',
        );

        expect(find.byTooltip(l10n.swpAction3), findsNothing);

        await app.tap(tester, l10n.reviewClear);
        await app.tap(tester, l10n.commonCancel);
        expect(app.path, '/session/$id/review');
        expect(
          (await tester.runAsync(
            () => app.database.select(app.database.sessionItems).get(),
          ))!.where((row) => row.decision == 'candidate'),
          hasLength(2),
        );
        await app.tap(tester, l10n.reviewClear);
        await app.tap(tester, l10n.reviewClearConfirm);
        await _until(
          tester,
          () => app.path == '/home',
          'Clearing the resumed review did not return to Home',
        );
        expect(
          (await tester.runAsync(
            () => app.database.select(app.database.sessionItems).get(),
          ))!.map((row) => row.decision),
          everyElement('keep'),
        );
        expect(app.trash.requests, isEmpty);

        await app.tap(tester, l10n.homeNewSession);
        await _until(
          tester,
          () => app.path == '/filter',
          'New session did not open filters',
        );
        await app.tap(tester, l10n.filterShowPhotos);
        await app.tap(tester, l10n.commonContinue);
        await _until(
          tester,
          () => find.text('1/3').evaluate().isNotEmpty,
          'New session did not start at the first photo',
        );
        final sessions = (await tester.runAsync(
          () => app.database.select(app.database.cleaningSessions).get(),
        ))!;
        expect(
          sessions.map((row) => row.status),
          unorderedEquals(['review', 'active']),
        );
        expect(tester.takeException(), isNull);
      } finally {
        await app.close(tester);
      }
    },
  );
}
