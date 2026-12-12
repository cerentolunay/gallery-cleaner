import 'package:gallery_cleaner/features/cleaning/application/session_controller.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/application/undo_decision.dart';
import 'package:gallery_cleaner/features/cleaning/domain/undo_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/review_providers.dart';
import 'package:gallery_cleaner/features/cleaning/application/review_controller.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'dart:collection';
import 'package:gallery_cleaner/features/cleaning/application/swipe_snapshot.dart';
import 'package:gallery_cleaner/features/home/application/home_overview.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_operation_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_recovery_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/resume_repository.dart';
import 'package:gallery_cleaner/features/cleaning/resume_providers.dart';
import 'package:gallery_cleaner/features/cleaning/trash_recovery_providers.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/app/navigation/launch_controller.dart';
import 'package:gallery_cleaner/app/navigation/launch_state_source.dart';
import 'package:gallery_cleaner/app/navigation/navigation_actions.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/data/fake_gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:go_router/go_router.dart';

import '../../features/gallery/support/fake_gallery_permission_gateway.dart';
import '../../features/settings/support/controlled_preferences_repository.dart';
import 'package:gallery_cleaner/features/settings/preferences_providers.dart';

CleaningSession session(String id, CleaningSessionStatus status) =>
    CleaningSession(
      id: id,
      filter: GalleryFilter(),
      status: status,
      revision: 1,
      createdAt: DateTime.utc(2026, 12, 8),
      updatedAt: DateTime.utc(2026, 12, 8),
    );

class FakeLaunchSource implements LaunchStateSource {
  LaunchSnapshot snapshot = const LaunchSnapshot(welcomeCompleted: true);
  Future<Result<LaunchSnapshot>>? pending;
  bool fail = false;
  bool failSave = false;
  int saves = 0;
  @override
  Future<Result<LaunchSnapshot>> load() =>
      pending ??
      Future.value(
        fail ? const Failed(Failure.galleryUnavailable) : Success(snapshot),
      );
  @override
  Future<Result<void>> completeWelcome() async {
    saves++;
    if (failSave) return const Failed(Failure.galleryUnavailable);
    snapshot = LaunchSnapshot(
      welcomeCompleted: true,
      resumableSessionId: snapshot.resumableSessionId,
      unresolvedSessionId: snapshot.unresolvedSessionId,
    );
    return const Success(null);
  }
}

class FakeNavigationRepository implements CleaningRepository {
  final sessions = <String, CleaningSession>{};
  final loads = Queue<Future<Result<CleaningSession?>>>();
  Future<Result<CleaningSession>>? pendingPause;
  Future<Result<CleaningSession>>? pendingResume;
  bool pauseFails = false;
  bool throwLoad = false;
  int loadCalls = 0;
  int pauseCalls = 0;
  int resumeCalls = 0;
  int forbiddenCalls = 0;
  @override
  Future<Result<CleaningSession?>> load(String id) async {
    loadCalls++;
    if (throwLoad) throw StateError('private-database-detail');
    return loads.isNotEmpty ? loads.removeFirst() : Success(sessions[id]);
  }

  @override
  Future<Result<CleaningSession>> pause(String id) async {
    pauseCalls++;
    if (pendingPause != null) return pendingPause!;
    if (pauseFails) return const Failed(Failure.galleryUnavailable);
    final value = session(id, CleaningSessionStatus.paused);
    sessions[id] = value;
    return Success(value);
  }

  @override
  Future<Result<CleaningSession>> resume(String id) async {
    resumeCalls++;
    if (pendingResume != null) return pendingResume!;
    final value = session(id, CleaningSessionStatus.active);
    sessions[id] = value;
    return Success(value);
  }

  Never forbidden() {
    forbiddenCalls++;
    throw StateError('Forbidden business mutation');
  }

  @override
  Future<Result<CleaningSession>> start(GalleryFilter filter) async =>
      forbidden();
  @override
  Future<Result<CleaningSession>> recordDecision({
    required String sessionId,
    required MediaId mediaId,
    required String eventId,
    required int revision,
    required SwipeDecision decision,
  }) async => forbidden();
  @override
  Future<Result<CleaningSession>> undo({
    required String sessionId,
    required String eventId,
    required int revision,
  }) async => forbidden();
}

class BlockingSession extends Notifier<CleaningSession?> {
  @override
  CleaningSession? build() => null;
  void set(CleaningSession? session) => state = session;
}

final fakeBlockingProvider =
    NotifierProvider<BlockingSession, CleaningSession?>(BlockingSession.new);

/// Navigation uses a synthetic session store. Its independent recovery store
/// must not open the production database or invent pending native operations.
/// Recovery composition with the real database is verified separately.
class NavigationRecoveryRepository implements TrashRecoveryRepository {
  int inventoryCalls = 0;
  int forbiddenCalls = 0;

  @override
  Future<Result<TrashRecoveryInventory>> inventory() async {
    inventoryCalls++;
    return Success(TrashRecoveryInventory(operationIds: []));
  }

  Never _unexpectedRecovery() {
    forbiddenCalls++;
    throw StateError('Navigation fixture has no recoverable operation');
  }

  @override
  Future<Result<TrashRecoveryOperation>> take(
    String operationId, {
    required String lease,
  }) async => _unexpectedRecovery();

  @override
  Future<Result<TrashExecutionReport>> apply(
    TrashRecoveryOperation operation,
    Map<String, TrashResult> results,
  ) async => _unexpectedRecovery();
}

class NavigationHarness {
  final launch = FakeLaunchSource();
  final permissions = FakeGalleryPermissionGateway()
    ..access = accessFor(PermissionState.authorized);
  final repository = FakeNavigationRepository();
  final recovery = NavigationRecoveryRepository();
  late ProviderContainer container;
  GoRouter get router => container.read(appRouterProvider);
  String get path => router.state.uri.path;
  Future<void> open(
    WidgetTester tester, {
    String initial = '/home',
    String locale = 'en',
    bool settle = true,
    UndoRepository? undoRepository,
    UndoTarget? undoTarget,
    bool reviewCandidate = false,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    container = ProviderContainer(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(
          ControlledPreferencesRepository(),
        ),
        savedSessionsPageProvider.overrideWith(
          (ref, cursor) async => ResumePage(items: []),
        ),
        trashRecoveryRepositoryProvider.overrideWithValue(recovery),
        reviewPageProvider.overrideWith(
          (ref, request) async => navigationReviewPage(
            request.sessionId,
            hasCandidate: reviewCandidate,
          ),
        ),
        sessionControllerProvider.overrideWithValue(
          SessionController(_NavigationSessions(repository)),
        ),
        reviewRepositoryProvider.overrideWithValue(
          NavigationReviewRepository(hasCandidate: reviewCandidate),
        ),
        undoTargetProvider.overrideWith((ref, id) async => undoTarget),
        if (undoRepository != null)
          undoDecisionProvider.overrideWithValue(
            UndoDecision(undoRepository, () => '0' * 32),
          ),
        launchStateSourceProvider.overrideWithValue(launch),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        galleryRepositoryProvider.overrideWithValue(FakeGalleryRepository()),
        navigationCleaningRepositoryProvider.overrideWithValue(repository),
        navigationBlockingSessionProvider.overrideWith(
          (ref) => ref.watch(fakeBlockingProvider),
        ),
        homeSessionLookupProvider.overrideWithValue((id) async {
          final value = repository.sessions[id];
          return Success(
            value == null
                ? null
                : SessionPosition(
                    session: value,
                    current: null,
                    ordinal: null,
                    total: 3,
                  ),
          );
        }),
        swipePositionLookupProvider.overrideWithValue((id) async {
          final value = repository.sessions[id];
          return Success(
            value == null
                ? null
                : SessionPosition(
                    session: value,
                    current: null,
                    ordinal: null,
                    total: 3,
                  ),
          );
        }),
        initialAppLocationProvider.overrideWithValue(initial),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(() => expect(repository.forbiddenCalls, 0));
    addTearDown(() => expect(recovery.forbiddenCalls, 0));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: GalleryCleanerApp(locale: Locale(locale)),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}

ReviewPage navigationReviewPage(String id, {required bool hasCandidate}) {
  final media = MediaRef(
    id: const MediaId(
      platform: MediaPlatform.android,
      nativeId: 'fixture-02',
      volume: 'external_primary',
    ),
    bytes: 2048,
    isFavorite: false,
  );
  return ReviewPage(
    sessionId: id,
    revision: 1,
    count: hasCandidate ? 1 : 0,
    knownBytes: hasCandidate ? 2048 : 0,
    unknownSizes: 0,
    items: hasCandidate ? [ReviewItem(0, media)] : [],
    nextAfter: null,
    blocked: false,
    hasRemainingPhotos: false,
  );
}

class NavigationReviewRepository implements ReviewRepository {
  NavigationReviewRepository({required this.hasCandidate});
  final bool hasCandidate;
  @override
  Future<Result<ReviewSelection>> prepare(
    String id,
    int revision, {
    required DecisionGuard isCurrent,
  }) async => isCurrent()
      ? Success(
          ReviewSelection(
            sessionId: id,
            revision: revision,
            items: navigationReviewPage(
              id,
              hasCandidate: hasCandidate,
            ).items.map((item) => item.media),
            protectedCount: 0,
            missingCount: 0,
          ),
        )
      : const Failed(Failure.galleryUnavailable);
  @override
  Future<Result<ReviewPage>> page(ReviewPageKey request) async => Success(
    navigationReviewPage(request.sessionId, hasCandidate: hasCandidate),
  );
  @override
  Future<Result<ReviewReceipt>> edit(
    ReviewCommand command, {
    required DecisionGuard isCurrent,
  }) async => const Failed(Failure.busy);
}

class _NavigationSessions implements SessionRepository {
  const _NavigationSessions(this.repository);
  final FakeNavigationRepository repository;
  @override
  Future<Result<CleaningSession?>> load(String id) => repository.load(id);
  @override
  Future<Result<CleaningSession>> transition(
    String id,
    SessionTransition command, {
    required int expectedRevision,
  }) async {
    final before = repository.sessions[id];
    final next = before == null
        ? null
        : SessionTransitionPolicy.next(before.status, command);
    if (before == null || next == null || before.revision != expectedRevision) {
      return const Failed(Failure.staleRevision);
    }
    final after = CleaningSession(
      id: id,
      filter: before.filter,
      status: next,
      revision: before.revision + 1,
      createdAt: before.createdAt,
      updatedAt: before.updatedAt,
      cursor: before.cursor,
    );
    repository.sessions[id] = after;
    return Success(after);
  }

  @override
  Future<Result<SessionPosition?>> position(String id) async =>
      repository.forbidden();
  @override
  Future<Result<CleaningSession>> start(
    GalleryFilter filter, {
    SnapshotCancellation? cancellation,
    void Function(int)? onProgress,
  }) async => repository.forbidden();
}
