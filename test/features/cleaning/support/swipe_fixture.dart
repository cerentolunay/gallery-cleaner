import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> swipeFixture(Color color) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 16, 24), Paint()..color = color);
  canvas.drawRect(
    const Rect.fromLTWH(2, 2, 5, 8),
    Paint()..color = Colors.white,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(16, 24);
  try {
    return (await image.toByteData(
      format: ui.ImageByteFormat.png,
    ))!.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}

final photoGesture = find.byKey(const ValueKey('swipe-gesture'));

bool photoDecisionReady(WidgetTester tester, {bool right = true}) {
  final shortcuts = find.ancestor(
    of: photoGesture,
    matching: find.byType(CallbackShortcuts),
  );
  if (shortcuts.evaluate().isEmpty) return false;
  final key = right
      ? LogicalKeyboardKey.arrowRight
      : LogicalKeyboardKey.arrowLeft;
  return tester
      .widget<CallbackShortcuts>(shortcuts.first)
      .bindings
      .keys
      .any((binding) => binding is SingleActivator && binding.trigger == key);
}

Future<void> sendPhotoDecisionKey(
  WidgetTester tester, {
  bool right = true,
}) async {
  Focus.of(tester.element(photoGesture)).requestFocus();
  await tester.pump();
  await tester.sendKeyEvent(
    right ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft,
  );
}

Future<void> swipePhoto(WidgetTester tester, {bool right = true}) async {
  await tester.ensureVisible(photoGesture);
  final distance = tester.getSize(photoGesture).width * (right ? .6 : -.6);
  await tester.timedDrag(
    photoGesture,
    Offset(distance, 0),
    const Duration(milliseconds: 500),
  );
  await tester.pump();
}
