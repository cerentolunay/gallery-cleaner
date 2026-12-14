import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'review_screen_integration_test.dart' show ReviewHarness;
import 'support/trash_execution_fixture.dart';

void main() {
  testWidgets(
    'late favorite after opening confirmation prevents every native request',
    (tester) async {
      final h = ReviewHarness(), trash = RecordingTrashGateway();
      await h.open(tester, trashEnabled: true, trash: trash);
      await h.tap(tester, h.l10n.reviewPrepare);
      h.f.gallery.favorite = true;
      await h.tap(tester, h.l10n.reviewSystemAction);
      expect(trash.requests, isEmpty);
      expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('two rapid system-action taps submit exactly one operation', (
    tester,
  ) async {
    final h = ReviewHarness(), trash = RecordingTrashGateway();
    final pending = Completer<TrashResult>();
    trash.onRequest = (_) => pending.future;
    await h.open(tester, trashEnabled: true, trash: trash);
    await h.tap(tester, h.l10n.reviewPrepare);
    final action = find.text(h.l10n.reviewSystemAction);
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.tap(action, warnIfMissed: false);
    for (var i = 0; i < 200 && trash.requests.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 5));
    }
    expect(trash.requests.length, 1);
    pending.complete(
      RecordingTrashGateway.outcome(
        trash.requests.single,
        TrashItemStatus.cancelled,
      ),
    );
    await h.idle(tester);
    expect(trash.requests.length, 1);
    expect(await tester.runAsync(() => h.f.count('trash_operation')), 2);
    expect(find.text(h.l10n.trashPartial), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'TR large-text confirmation exposes semantics, keyboard focus and safe escape without animation',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final h = ReviewHarness(), trash = RecordingTrashGateway();
        await h.open(
          tester,
          language: 'tr',
          scale: 2,
          trashEnabled: true,
          trash: trash,
        );
        await h.tap(tester, h.l10n.reviewPrepare);
        final action = find.widgetWithText(
          FilledButton,
          h.l10n.reviewSystemAction,
        );
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(action).label,
          contains(h.l10n.reviewSystemAction),
        );
        final context = tester.element(find.byType(AlertDialog));
        expect(MediaQuery.disableAnimationsOf(context), isTrue);
        expect(ModalRoute.of(context)!.transitionDuration, Duration.zero);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(
          FocusManager.instance.primaryFocus?.context
              ?.findAncestorWidgetOfExactType<AlertDialog>(),
          isNotNull,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await h.idle(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(trash.requests, isEmpty);
        expect(await tester.runAsync(() => h.f.count('trash_operation')), 0);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );
}
