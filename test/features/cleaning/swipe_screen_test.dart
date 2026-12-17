import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/app/navigation/navigation_actions.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_snapshot.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/swipe_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/photo_card.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import '../gallery/support/controlled_gallery_repository.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'support/swipe_fixture.dart';

const photoId = MediaId(
  platform: MediaPlatform.android,
  nativeId: 'synthetic-photo',
  volume: 'fixture',
);
MediaRef photo({bool? favorite = false, MediaId id = photoId}) =>
    MediaRef(id: id, width: 16, height: 24, isFavorite: favorite);
SessionPosition position({
  String id = 'fixture-session',
  int total = 3,
  int? ordinal = 1,
  CleaningSessionStatus status = CleaningSessionStatus.active,
}) => SessionPosition(
  session: CleaningSession(
    id: id,
    filter: GalleryFilter(albumId: 'private-fixture-album'),
    status: status,
    revision: 2,
    cursor: ordinal,
    createdAt: DateTime.utc(2026, 12, 11),
    updatedAt: DateTime.utc(2026, 12, 11),
  ),
  current: ordinal == null ? null : photo(),
  ordinal: ordinal,
  total: total,
);

class Gallery extends ControlledGalleryRepository {
  Result<MediaRef?> resolved = Success(photo());
  Future<Result<MediaRef?>>? pending;
  Uint8List? preview;
  int resolves = 0;
  @override
  Future<Result<MediaRef?>> resolve(MediaId id) {
    resolves++;
    return pending ?? Future.value(resolved);
  }

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) async {
    thumbnailCalls++;
    return Success(preview);
  }
}

class StaleResumeProblem extends NavigationActions {
  @override
  NavigationProblem? build() => NavigationProblem.resumeFailed;
}

class RecoveryWriteController extends SwipeController {
  @override
  SwipeWriteState build() => const SwipeWriteState(trashInDoubt: true);
}

class PendingReviewController extends SwipeController {
  final result = Completer<CleaningSession?>();
  int calls = 0;
  @override
  SwipeWriteState build() => const SwipeWriteState();
  @override
  Future<CleaningSession?> openReview(String id) {
    calls++;
    return result.future;
  }
}

class Harness {
  final gallery = Gallery();
  final permissions = FakeGalleryPermissionGateway()
    ..access = accessFor(PermissionState.authorized);
  late ProviderContainer container;
  SwipePositionLookup lookup = (_) async => Success(position());
  int reads = 0, backs = 0;
  final decisions = <SwipeDecision>[];
  final reviews = <CleaningSession>[];
  SessionPhotoDecision? decisionCallback;
  Future<void> open(
    WidgetTester tester, {
    bool production = false,
    bool staleResumeProblem = false,
    bool settle = true,
    String locale = 'en',
    double scale = 1,
    bool dark = false,
    bool trashInDoubt = false,
    bool reduced = true,
    SwipeController Function()? writeController,
  }) async {
    container = ProviderContainer(
      overrides: [
        if (trashInDoubt)
          swipeControllerProvider.overrideWith(RecoveryWriteController.new),
        if (writeController != null)
          swipeControllerProvider.overrideWith(writeController),
        undoTargetProvider.overrideWith((ref, id) async => null),
        if (staleResumeProblem)
          navigationActionsProvider.overrideWith(StaleResumeProblem.new),
        swipePositionLookupProvider.overrideWithValue((id) {
          reads++;
          return lookup(id);
        }),
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        galleryRepositoryProvider.overrideWithValue(gallery),
      ],
    );
    await container.read(galleryPermissionProvider.notifier).refresh();
    addTearDown(() async {
      container.dispose();
      await gallery.changes.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: dark ? GalleryTheme.dark : GalleryTheme.light,
          locale: Locale(locale),
          localizationsDelegates: GalleryLocalizations.localizationsDelegates,
          supportedLocales: GalleryLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduced,
            ),
            child: child!,
          ),
          home: SwipeScreen(
            sessionId: 'fixture-session',
            onBack: () => backs++,
            onReview: reviews.add,
            onDecision: production
                ? null
                : decisionCallback ??
                      (position, decision) async {
                        decisions.add(decision);
                        return true;
                      },
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
      await decode(tester);
    } else {
      await tester.pump();
    }
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
    });
  }

  Future<void> decode(WidgetTester tester) async {
    if (find.byType(PhotoCard).evaluate().isNotEmpty &&
        gallery.preview != null) {
      await tester.runAsync(
        () => precacheImage(
          MemoryImage(gallery.preview!),
          tester.element(find.byType(PhotoCard)),
          onError: (_, _) {},
        ),
      );
      await tester.pumpAndSettle();
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Uint8List image;
  setUpAll(() async => image = await swipeFixture(Colors.orange));
  late Harness h;
  setUp(() {
    h = Harness();
    h.gallery.preview = image;
  });
  testWidgets(
    'real projection displays photo and current ordinal without exposing identifiers',
    (tester) async {
      await h.open(tester);
      expect(find.text('2/3'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
      expect(find.textContaining('private-fixture-album'), findsNothing);
      expect(h.gallery.resolves, 1);
      expect(h.gallery.pageCalls, 0);
      await tester.ensureVisible(photoGesture);
      await tester.pumpAndSettle();
      await swipePhoto(tester);
      await tester.pumpAndSettle();
      expect(h.decisions, [SwipeDecision.keep]);
    },
  );
  testWidgets(
    'actual capture date and known byte size are shown without invented metadata',
    (tester) async {
      final captured = DateTime.utc(2026, 12, 10, 8, 30);
      h.gallery.resolved = Success(
        MediaRef(
          id: photoId,
          width: 16,
          height: 24,
          capturedAt: captured,
          bytes: 1500,
          isFavorite: false,
        ),
      );
      await h.open(tester);
      final l = GalleryLocalizations.of(
        tester.element(find.byType(SwipeScreen)),
      );
      expect(find.text(l.photoCaptureDate(captured.toLocal())), findsOneWidget);
      expect(find.text(l.photoSizeEstimate('1.5 kB')), findsOneWidget);
      expect(find.textContaining('private-fixture-album'), findsNothing);
      expect(h.decisions, isEmpty);
    },
  );
  testWidgets(
    'finish and review is visible below photo actions without permanent instructions or a grid icon',
    (tester) async {
      await h.open(tester);
      final l = GalleryLocalizations.of(
        tester.element(find.byType(SwipeScreen)),
      );
      final review = find.byKey(const ValueKey('swipe-review-action'));
      expect(find.text(l.swipeReviewAction), findsOneWidget);
      expect(find.text(l.swipeGestureHelp), findsNothing);
      expect(find.byIcon(Icons.grid_view_outlined), findsNothing);
      expect(
        tester.getTopLeft(review).dy,
        greaterThan(
          tester.getBottomLeft(find.byKey(const ValueKey('swipe-actions'))).dy,
        ),
      );
      expect(h.decisions, isEmpty);
    },
  );
  for (final language in ['tr', 'en']) {
    for (final viewport in [
      (const Size(390, 844), 1.0),
      (const Size(320, 640), 2.0),
    ]) {
      testWidgets(
        '$language ${viewport.$1} ${viewport.$2}x finish remains reachable with limited access, favorite and metadata',
        (tester) async {
          tester.view.physicalSize = viewport.$1;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          h.permissions.access = accessFor(PermissionState.limited);
          h.gallery.resolved = Success(
            MediaRef(
              id: photoId,
              width: 16,
              height: 24,
              capturedAt: DateTime.utc(2026, 12, 10, 8, 30),
              bytes: 2400000,
              isFavorite: true,
            ),
          );
          final controller = PendingReviewController();
          await h.open(
            tester,
            locale: language,
            scale: viewport.$2,
            writeController: () => controller,
          );
          final l = GalleryLocalizations.of(
            tester.element(find.byType(SwipeScreen)),
          );
          expect(find.text(l.permissionLimited), findsOneWidget);
          expect(find.text(l.favoriteExplanation), findsOneWidget);
          final action = find.byKey(const ValueKey('swipe-review-action'));
          expect(action.hitTestable(), findsOneWidget);
          final before = tester.getRect(action);
          expect(before.top, greaterThan(0));
          expect(before.bottom, lessThanOrEqualTo(viewport.$1.height));
          expect(
            tester
                .widget<FilledButton>(
                  find.descendant(
                    of: action,
                    matching: find.byType(FilledButton),
                  ),
                )
                .onPressed,
            isNotNull,
          );
          await tester.drag(
            find.byType(SingleChildScrollView).first,
            const Offset(0, -200),
          );
          await tester.pumpAndSettle();
          expect(action.hitTestable(), findsOneWidget);
          expect(tester.getRect(action), before);
          await tester.tap(action);
          await tester.pump();
          expect(controller.calls, 1);
          controller.result.complete(
            position(status: CleaningSessionStatus.review).session,
          );
          await tester.pumpAndSettle();
          expect(h.reviews, hasLength(1));
          expect(h.decisions, isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  for (final reduced in [true, false]) {
    testWidgets(
      'reduced=$reduced downward photo gesture uses close without recording a choice',
      (tester) async {
        await h.open(tester, reduced: reduced, settle: false);
        for (
          var frame = 0;
          frame < 20 && find.byType(PhotoCard).evaluate().isEmpty;
          frame++
        ) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(find.byType(PhotoCard), findsOneWidget);
        await h.decode(tester);
        final beforeReads = h.reads;
        await tester.ensureVisible(photoGesture);
        await tester.timedDrag(
          photoGesture,
          const Offset(0, 160),
          const Duration(milliseconds: 700),
        );
        await tester.pumpAndSettle();
        expect(h.backs, 1);
        expect(h.decisions, isEmpty);
        expect(h.reviews, isEmpty);
        expect(h.reads, beforeReads);
        expect(find.text('2/3'), findsOneWidget);
      },
    );
  }
  testWidgets('stale photo exit cannot navigate after permission revocation', (
    tester,
  ) async {
    await h.open(tester);
    final oldExit = tester.widget<PhotoCard>(find.byType(PhotoCard)).onExit!;
    h.permissions.access = accessFor(PermissionState.denied);
    await h.container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    oldExit();
    expect(h.backs, 0);
    expect(h.decisions, isEmpty);
    expect(find.byType(PhotoCard), findsNothing);
  });
  testWidgets('stale photo exit cannot bypass a pending decision write', (
    tester,
  ) async {
    final pending = Completer<bool>();
    h.decisionCallback = (_, decision) {
      h.decisions.add(decision);
      return pending.future;
    };
    await h.open(tester);
    final oldExit = tester.widget<PhotoCard>(find.byType(PhotoCard)).onExit!;
    await tester.tap(find.byTooltip('Keep'));
    await tester.pumpAndSettle();
    oldExit();
    expect(h.backs, 0);
    expect(h.decisions, [SwipeDecision.keep]);
    pending.complete(false);
    await tester.pumpAndSettle();
  });
  testWidgets(
    'rapid finish taps open review once and lock close until resolved',
    (tester) async {
      final controller = PendingReviewController();
      await h.open(tester, writeController: () => controller);
      final action = find.byKey(const ValueKey('swipe-review-action'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.tap(action);
      await tester.pump();
      expect(controller.calls, 1);
      expect(
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.close))
            .onPressed,
        isNull,
      );
      expect(tester.widget<PhotoCard>(find.byType(PhotoCard)).enabled, isFalse);
      await tester.binding.handlePopRoute();
      expect(h.backs, 0);
      controller.result.complete(
        position(status: CleaningSessionStatus.review).session,
      );
      await tester.pumpAndSettle();
      expect(h.reviews, hasLength(1));
      expect(h.decisions, isEmpty);
    },
  );
  testWidgets(
    'permission change during finish rejects the stale review route',
    (tester) async {
      final controller = PendingReviewController();
      await h.open(tester, writeController: () => controller);
      final action = find.byKey(const ValueKey('swipe-review-action'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      h.permissions.access = accessFor(PermissionState.denied);
      await h.container.read(galleryPermissionProvider.notifier).refresh();
      controller.result.complete(
        position(status: CleaningSessionStatus.review).session,
      );
      await tester.pumpAndSettle();
      expect(controller.calls, 1);
      expect(h.reviews, isEmpty);
      expect(h.decisions, isEmpty);
    },
  );
  testWidgets(
    'button exit animation locks close, undo and review before persistence starts',
    (tester) async {
      await h.open(tester, reduced: false, settle: false);
      for (
        var frame = 0;
        frame < 20 && find.byType(PhotoCard).evaluate().isEmpty;
        frame++
      ) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await h.decode(tester);
      await tester.ensureVisible(find.byTooltip('Keep'));
      await tester.tap(find.byTooltip('Keep'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(h.decisions, isEmpty);
      expect(
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.close))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo))
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      expect(h.backs, 0);
      await tester.pumpAndSettle();
      expect(h.decisions, [SwipeDecision.keep]);
      expect(tester.takeException(), isNull);
    },
  );
  for (final favorite in [true, null]) {
    testWidgets(
      'fresh favorite=$favorite overrides the snapshot and protects candidate',
      (tester) async {
        h.gallery.resolved = Success(photo(favorite: favorite));
        await h.open(tester);
        expect(photoDecisionReady(tester, right: false), isFalse);
        expect(photoDecisionReady(tester), isTrue);
      },
    );
  }
  testWidgets(
    'production composition exposes the real decision path without fake progress',
    (tester) async {
      await h.open(tester, production: true);
      expect(
        find.text('Photo decisions are currently unavailable.'),
        findsNothing,
      );
      expect(photoDecisionReady(tester), isTrue);
      expect(photoDecisionReady(tester, right: false), isTrue);
      expect(h.decisions, isEmpty);
      expect(find.text('2/3'), findsOneWidget);
    },
  );
  testWidgets(
    'explicit retry replaces a corrupt cached preview with fresh bytes',
    (tester) async {
      h.gallery.preview = Uint8List.fromList([1, 2, 3]);
      await h.open(tester);
      expect(find.text('Preview unavailable'), findsOneWidget);
      expect(h.gallery.thumbnailCalls, 1);
      h.gallery.preview = image;
      await tester.scrollUntilVisible(
        find.text('Reload preview'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reload preview'));
      await tester.pumpAndSettle();
      await h.decode(tester);
      expect(h.gallery.thumbnailCalls, 2);
      expect(find.text('Preview unavailable'), findsNothing);
    },
  );
  testWidgets(
    'a previous Home resume error is not mislabeled as a new pause failure',
    (tester) async {
      await h.open(tester, staleResumeProblem: true);
      expect(find.byType(Image), findsOneWidget);
      expect(find.textContaining('could not be paused'), findsNothing);
      expect(find.textContaining('could not be resumed'), findsNothing);
    },
  );
  testWidgets('missing photo preserves a safe back and explicit retry', (
    tester,
  ) async {
    h.gallery.resolved = const Success(null);
    await h.open(tester);
    expect(find.byType(PhotoCard), findsNothing);
    expect(
      find.textContaining('This photo is no longer accessible.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byTooltip('Return to home'));
    await tester.tap(find.byTooltip('Return to home'));
    expect(h.backs, 1);
  });
  testWidgets('loading does not render an old photo', (tester) async {
    final pending = Completer<Result<SessionPosition?>>();
    h.lookup = (_) => pending.future;
    await h.open(tester, settle: false);
    await tester.pumpAndSettle();
    expect(find.text('Loading your photo…'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    pending.complete(Success(position()));
    await tester.pumpAndSettle();
    await h.decode(tester);
    expect(find.text('2/3'), findsOneWidget);
  });
  testWidgets(
    'storage failure is private, has no automatic retry, and explicit retry works',
    (tester) async {
      h.lookup = (_) async => throw StateError('private-native-path');
      await h.open(tester);
      expect(find.textContaining('private-native-path'), findsNothing);
      expect(
        find.text('The photo session could not be loaded. Try again.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 30));
      expect(h.reads, 1);
      h.lookup = (_) async => Success(position());
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      await h.decode(tester);
      expect(h.reads, 2);
      expect(find.byType(Image), findsOneWidget);
    },
  );
  testWidgets('identity mismatch never reaches gallery resolve', (
    tester,
  ) async {
    h.lookup = (_) async => Success(position(id: 'different-fixture'));
    await h.open(tester);
    expect(h.gallery.resolves, 0);
    expect(find.byType(Image), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });
  testWidgets('resolved identity mismatch is a safe error', (tester) async {
    h.gallery.resolved = Success(
      photo(
        id: const MediaId(
          platform: MediaPlatform.android,
          nativeId: 'different-fixture',
        ),
      ),
    );
    await h.open(tester);
    expect(find.byType(Image), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });
  testWidgets(
    'empty snapshot and unknown cursor are not invented as photo one',
    (tester) async {
      h.lookup = (_) async => Success(position(total: 0, ordinal: null));
      await h.open(tester);
      expect(find.text('No photos to review'), findsOneWidget);
      expect(find.text('1/3'), findsNothing);
      expect(h.gallery.resolves, 0);
    },
  );
  testWidgets('recovery session is read only and cannot load photo content', (
    tester,
  ) async {
    h.lookup = (_) async =>
        Success(position(status: CleaningSessionStatus.recoveryRequired));
    await h.open(tester);
    expect(find.byType(PhotoCard), findsNothing);
    expect(find.textContaining('read-only'), findsOneWidget);
  });
  testWidgets(
    'revocation while resolving drops the late photo and closes access',
    (tester) async {
      final pending = Completer<Result<MediaRef?>>();
      h.gallery.pending = pending.future;
      await h.open(tester, settle: false);
      await tester.pumpAndSettle();
      h.permissions.access = accessFor(PermissionState.denied);
      await h.container.read(galleryPermissionProvider.notifier).refresh();
      pending.complete(Success(photo()));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      expect(find.byType(PhotoCard), findsNothing);
      expect(
        find.textContaining('Photo access is unavailable.'),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'library change rechecks favorite metadata and clears the previous frame',
    (tester) async {
      await h.open(tester);
      h.gallery.resolved = Success(photo(favorite: true));
      h.gallery.changes.add(null);
      await tester.pumpAndSettle();
      await h.decode(tester);
      expect(h.gallery.resolves, 2);
      expect(photoDecisionReady(tester, right: false), isFalse);
    },
  );
  testWidgets(
    'limited scope is explicit and preview failure leaves safe controls',
    (tester) async {
      h.permissions.access = accessFor(PermissionState.limited);
      h.gallery.preview = null;
      await h.open(tester);
      expect(
        find.text('Only the photos you selected are available.'),
        findsOneWidget,
      );
      expect(find.text('Preview unavailable'), findsOneWidget);
      expect(find.text('Reload preview'), findsOneWidget);
      expect(photoDecisionReady(tester), isFalse);
    },
  );
  for (final locale in ['tr', 'en']) {
    for (final dark in [false, true]) {
      testWidgets(
        'full $locale dark=$dark 320px/200% screen scrolls vertically without a decision',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await h.open(
            tester,
            locale: locale,
            scale: 2,
            dark: dark,
            production: true,
          );
          final back = find.byIcon(Icons.close);
          final bar = find.byType(AppBar);
          expect(find.descendant(of: bar, matching: back), findsOneWidget);
          expect(
            find.descendant(of: bar, matching: find.byIcon(Icons.undo)),
            findsNothing,
            reason: 'Undo is the center labeled control below the photo.',
          );
          expect(find.byKey(const ValueKey('swipe-actions')), findsOneWidget);
          expect(find.byIcon(Icons.undo), findsOneWidget);
          expect(find.byIcon(Icons.delete_outline), findsOneWidget);
          expect(find.byIcon(Icons.check), findsOneWidget);
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -300),
          );
          await tester.pumpAndSettle();
          await tester.tap(back);
          expect(h.backs, 1);
          expect(h.decisions, isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
