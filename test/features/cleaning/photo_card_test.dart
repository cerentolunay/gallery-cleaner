import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/photo_card.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/swipe_motion.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';
import 'support/swipe_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Uint8List image;
  setUpAll(() async => image = await swipeFixture(Colors.blue));
  late StateSetter update;
  late PhotoDecision? callback;
  late VoidCallback? exitCallback;
  late int exits;
  late Object identity;
  late bool candidate, enabled;
  late List<SwipeDecision> decisions;
  setUp(() {
    identity = 0;
    candidate = enabled = true;
    decisions = [];
    exits = 0;
    exitCallback = null;
    callback = (decision) async {
      decisions.add(decision);
      return true;
    };
  });
  final gesture = find.byKey(const ValueKey('swipe-gesture'));
  final exitGesture = find.byKey(const ValueKey('photo-exit-gesture'));
  Future<void> open(
    WidgetTester tester, {
    bool reduced = false,
    String locale = 'en',
    double scale = 1,
    bool dark = false,
    Uint8List? bytes,
    bool corrupt = false,
    ScrollController? scrollController,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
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
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                controller: scrollController,
                child: Column(
                  children: [
                    StatefulBuilder(
                      builder: (context, setState) {
                        update = setState;
                        return PhotoCard(
                          identity: identity,
                          bytes: corrupt
                              ? Uint8List.fromList([1, 2, 3])
                              : bytes ?? image,
                          candidateAllowed: candidate,
                          enabled: enabled,
                          onDecision: callback,
                          onExit: exitCallback,
                          onRetry: () {},
                        );
                      },
                    ),
                    if (scrollController != null) const SizedBox(height: 1200),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (!corrupt) {
      await tester.runAsync(
        () => precacheImage(
          MemoryImage(bytes ?? image),
          tester.element(find.byType(PhotoCard)),
        ),
      );
    }
    await tester.pumpAndSettle();
  }

  Future<void> drag(WidgetTester tester, double dx, {double dy = 0}) async {
    await tester.timedDrag(
      gesture,
      Offset(dx, dy),
      const Duration(milliseconds: 700),
    );
    await tester.pumpAndSettle();
  }

  test(
    'distance threshold, minimum fling travel and direction are enforced',
    () {
      expect(
        SwipeMotion.accepts(dx: 25, dy: 0, velocity: 0, width: 100),
        isTrue,
      );
      expect(
        SwipeMotion.accepts(dx: 24.9, dy: 0, velocity: 0, width: 100),
        isFalse,
      );
      expect(
        SwipeMotion.accepts(dx: -10, dy: 0, velocity: -800, width: 100),
        isTrue,
      );
      expect(
        SwipeMotion.accepts(dx: -9, dy: 0, velocity: -9000, width: 100),
        isFalse,
      );
      expect(
        SwipeMotion.accepts(dx: -10, dy: 0, velocity: 9000, width: 100),
        isFalse,
      );
      expect(
        SwipeMotion.accepts(dx: 50, dy: 51, velocity: 9000, width: 100),
        isFalse,
      );
      expect(
        SwipeMotion.accepts(dx: 50, dy: 0, velocity: 0, width: 0),
        isFalse,
      );
    },
  );
  for (final pair in [
    (180.0, SwipeDecision.keep),
    (-180.0, SwipeDecision.candidate),
  ]) {
    testWidgets(
      'drag ${pair.$1} follows vertical changes and exits continuously',
      (tester) async {
        await open(tester);
        final pointer = await tester.startGesture(tester.getCenter(gesture));
        final motion = find.byKey(const ValueKey('swipe-photo-motion'));
        await pointer.moveBy(Offset(pair.$1 / 2, -24));
        await tester.pump();
        final high = tester
            .widget<Transform>(motion)
            .transform
            .getTranslation();
        await pointer.moveBy(const Offset(0, 48));
        await tester.pump();
        final low = tester.widget<Transform>(motion).transform.getTranslation();
        expect(high.y, closeTo(-24, .01));
        expect(low.x, closeTo(high.x, .01));
        expect(low.y, closeTo(24, .01));
        await pointer.moveBy(Offset(pair.$1 / 2, -8));
        await tester.pump();
        final released = tester
            .widget<Transform>(motion)
            .transform
            .getTranslation();
        expect(released.x.sign, pair.$1.sign);
        expect(released.y, closeTo(16, .01));
        expect(decisions, isEmpty);
        await pointer.up();
        await tester.pump();
        final firstFrame = tester
            .widget<Transform>(motion)
            .transform
            .getTranslation();
        expect(firstFrame.y, closeTo(released.y, .01));
        await tester.pump(const Duration(milliseconds: 75));
        final moving = tester
            .widget<Transform>(motion)
            .transform
            .getTranslation();
        expect(moving.x.abs(), greaterThan(released.x.abs()));
        expect(moving.y, greaterThan(released.y));
        await tester.pumpAndSettle();
        expect(decisions, [pair.$2]);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final right in [true, false]) {
    testWidgets('arrow key right=$right uses the same decision path', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Keep'), findsOneWidget);
      expect(find.text('Add candidate'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
      await sendPhotoDecisionKey(tester, right: right);
      await tester.pumpAndSettle();
      expect(decisions, [right ? SwipeDecision.keep : SwipeDecision.candidate]);
    });
  }
  for (final decision in SwipeDecision.values) {
    testWidgets(
      'labeled $decision action shares gesture and keyboard single flight',
      (tester) async {
        final pending = Completer<bool>();
        callback = (value) {
          decisions.add(value);
          return pending.future;
        };
        await open(tester);
        final action = find.byKey(
          ValueKey(
            decision == SwipeDecision.keep
                ? 'swipe-keep-action'
                : 'swipe-candidate-action',
          ),
        );
        final button = find.descendant(
          of: action,
          matching: find.byType(IconButton),
        );
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pump();
        expect(
          decisions,
          isEmpty,
          reason: 'Buttons use the same exit animation.',
        );
        await sendPhotoDecisionKey(tester);
        await tester.pumpAndSettle();
        expect(decisions, [decision]);
        expect(tester.widget<IconButton>(button).onPressed, isNull);
        await tester.drag(gesture, const Offset(-180, 0));
        await tester.pump();
        expect(decisions, [decision]);
        pending.complete(true);
        await tester.pumpAndSettle();
        expect(tester.widget<IconButton>(button).onPressed, isNull);
      },
    );
  }
  testWidgets(
    'favorite protection disables candidate button while keep remains available',
    (tester) async {
      candidate = false;
      await open(tester);
      IconButton button(String key) => tester.widget<IconButton>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(IconButton),
        ),
      );
      expect(button('swipe-candidate-action').onPressed, isNull);
      expect(button('swipe-keep-action').onPressed, isNotNull);
      expect(decisions, isEmpty);
    },
  );
  testWidgets('short slow drag returns without recording a decision', (
    tester,
  ) async {
    await open(tester);
    await drag(tester, 30);
    expect(decisions, isEmpty);
    final transform = tester.widget<Transform>(
      find.descendant(of: gesture, matching: find.byType(Transform)).first,
    );
    final settled = transform.transform.getTranslation();
    expect(settled.x, 0);
    expect(settled.y, 0);
  });
  testWidgets(
    'downward photo gesture wins over the outer scroll and exits without a decision',
    (tester) async {
      exitCallback = () => exits++;
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await open(tester, scrollController: scroll);
      await drag(tester, 12, dy: 150);
      expect(exits, 1);
      expect(scroll.offset, 0);
      expect(decisions, isEmpty);
      final motion = tester.widget<Transform>(
        find.byKey(const ValueKey('swipe-photo-motion')),
      );
      expect(motion.transform.getTranslation().x, 0);
      expect(motion.transform.getTranslation().y, 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'upward drag on the photo scrolls a tall large-text screen without exiting or deciding',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      exitCallback = () => exits++;
      await open(tester, scale: 2, scrollController: scroll);
      expect(scroll.offset, 0);
      await drag(tester, 0, dy: -140);
      expect(scroll.offset, greaterThan(80));
      expect(exits, 0);
      expect(decisions, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('short and upward gestures keep the photo and its decisions', (
    tester,
  ) async {
    exitCallback = () => exits++;
    await open(tester);
    await drag(tester, 0, dy: 35);
    await drag(tester, 0, dy: -160);
    expect(exits, 0);
    expect(decisions, isEmpty);
    await drag(tester, 180);
    expect(exits, 0);
    expect(decisions, [SwipeDecision.keep]);
  });
  testWidgets('disabled photo has no downward exit recognizer', (tester) async {
    exitCallback = () => exits++;
    enabled = false;
    await open(tester);
    expect(tester.widget<RawGestureDetector>(exitGesture).gestures, isEmpty);
    await drag(tester, 0, dy: 160);
    expect(exits, 0);
    expect(decisions, isEmpty);
  });
  testWidgets('a pending decision blocks downward exit until it settles', (
    tester,
  ) async {
    final pending = Completer<bool>();
    callback = (decision) {
      decisions.add(decision);
      return pending.future;
    };
    exitCallback = () => exits++;
    await open(tester, reduced: true);
    await sendPhotoDecisionKey(tester);
    await tester.pumpAndSettle();
    expect(tester.widget<RawGestureDetector>(exitGesture).gestures, isEmpty);
    await drag(tester, 0, dy: 160);
    expect(exits, 0);
    expect(decisions, [SwipeDecision.keep]);
    pending.complete(false);
    await tester.pumpAndSettle();
    await drag(tester, 0, dy: 160);
    expect(exits, 1);
    expect(decisions, [SwipeDecision.keep]);
  });
  testWidgets(
    'downward settling shares the single flight lock and revocation cancels exit',
    (tester) async {
      exitCallback = () => exits++;
      await open(tester);
      await tester.timedDrag(
        gesture,
        const Offset(0, 150),
        const Duration(milliseconds: 700),
      );
      await tester.pump(const Duration(milliseconds: 20));
      expect(exits, 0);
      expect(tester.widget<RawGestureDetector>(exitGesture).gestures, isEmpty);
      await sendPhotoDecisionKey(tester);
      update(() => enabled = false);
      await tester.pumpAndSettle();
      expect(exits, 0);
      expect(decisions, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('protected candidate snaps back but keep remains available', (
    tester,
  ) async {
    candidate = false;
    await open(tester);
    await drag(tester, -180);
    expect(decisions, isEmpty);
    await drag(tester, 180);
    expect(decisions, [SwipeDecision.keep]);
  });
  testWidgets('three successive photos each accept a left swipe', (
    tester,
  ) async {
    var index = 0;
    callback = (decision) async {
      decisions.add(decision);
      update(() => identity = ++index);
      return true;
    };
    await open(tester);
    for (var n = 0; n < 3; n++) {
      await drag(tester, -180);
    }
    expect(decisions, List.filled(3, SwipeDecision.candidate));
    expect(index, 3);
  });
  testWidgets('animation and pending callback reject key and gesture repeats', (
    tester,
  ) async {
    final pending = Completer<bool>();
    callback = (decision) {
      decisions.add(decision);
      return pending.future;
    };
    await open(tester);
    await tester.ensureVisible(gesture);
    await tester.pumpAndSettle();
    await sendPhotoDecisionKey(tester);
    await sendPhotoDecisionKey(tester);
    expect(decisions, isEmpty, reason: 'Callback waits for the animation');
    await tester.pumpAndSettle();
    expect(decisions, [SwipeDecision.keep]);
    await tester.drag(gesture, const Offset(-180, 0));
    await tester.pump();
    expect(decisions.length, 1);
    pending.complete(true);
    await tester.pumpAndSettle();
    // The owner must supply another photo before this accepted item unlocks.
    await sendPhotoDecisionKey(tester);
    await tester.pumpAndSettle();
    expect(decisions.length, 1);
  });
  testWidgets('failed callback keeps this photo and permits explicit retry', (
    tester,
  ) async {
    callback = (decision) async {
      decisions.add(decision);
      return false;
    };
    await open(tester);
    await drag(tester, 180);
    expect(
      find.textContaining('Your choice could not be saved.'),
      findsOneWidget,
    );
    await drag(tester, 180);
    expect(decisions.length, 2);
  });
  testWidgets('revoking eligibility during animation cancels the callback', (
    tester,
  ) async {
    await open(tester);
    await tester.ensureVisible(gesture);
    await tester.pumpAndSettle();
    await sendPhotoDecisionKey(tester);
    await tester.pump(const Duration(milliseconds: 50));
    update(() => enabled = false);
    await tester.pumpAndSettle();
    expect(decisions, isEmpty);
  });
  testWidgets('revocation and regrant do not unlock an outstanding callback', (
    tester,
  ) async {
    final pending = Completer<bool>();
    callback = (decision) {
      decisions.add(decision);
      return pending.future;
    };
    await open(tester, reduced: true);
    await tester.ensureVisible(gesture);
    await tester.pumpAndSettle();
    await sendPhotoDecisionKey(tester);
    await tester.pump();
    update(() => enabled = false);
    await tester.pump();
    update(() => enabled = true);
    await tester.pumpAndSettle();
    await sendPhotoDecisionKey(tester);
    expect(decisions.length, 1);
    pending.complete(false);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('could not be saved'),
      findsNothing,
      reason: 'Stale callback cannot change the new view',
    );
  });
  testWidgets(
    'a successful late callback keeps the same photo locked after regrant',
    (tester) async {
      final pending = Completer<bool>();
      callback = (decision) {
        decisions.add(decision);
        return pending.future;
      };
      await open(tester, reduced: true);
      await tester.ensureVisible(gesture);
      await tester.pumpAndSettle();
      await sendPhotoDecisionKey(tester);
      await tester.pump();
      update(() => enabled = false);
      await tester.pump();
      update(() => enabled = true);
      await tester.pumpAndSettle();
      pending.complete(true);
      await tester.pumpAndSettle();
      expect(photoDecisionReady(tester), isFalse);
      expect(decisions.length, 1);
    },
  );
  testWidgets('disposing during animation cannot deliver a late callback', (
    tester,
  ) async {
    await open(tester);
    await tester.ensureVisible(gesture);
    await tester.pumpAndSettle();
    await sendPhotoDecisionKey(tester);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(decisions, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('corrupt preview closes both decision paths', (tester) async {
    await open(tester, corrupt: true);
    expect(find.text('Preview unavailable'), findsOneWidget);
    expect(photoDecisionReady(tester), isFalse);
    await drag(tester, -180);
    expect(decisions, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('custom semantics action uses the same callback', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await open(tester, reduced: true);
      final node = tester.getSemantics(gesture);
      final ids = node.getSemanticsData().customSemanticsActionIds!;
      final id = ids.firstWhere(
        (id) => CustomSemanticsAction.getAction(id)!.label == 'Keep',
      );
      node.owner!.performAction(node.id, SemanticsAction.customAction, id);
      await tester.pumpAndSettle();
      expect(decisions, [SwipeDecision.keep]);
    } finally {
      semantics.dispose();
    }
  });
  for (final locale in ['tr', 'en']) {
    for (final dark in [false, true]) {
      testWidgets('$locale dark=$dark 320px / 200% / reduced motion fits', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await open(tester, reduced: true, locale: locale, scale: 2, dark: dark);
        await tester.ensureVisible(gesture);
        await tester.pumpAndSettle();
        await swipePhoto(tester);
        await tester.pumpAndSettle();
        expect(decisions, [SwipeDecision.keep]);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
