import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_probe_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/trash_probe_screen.dart';
import 'package:gallery_cleaner/features/cleaning/trash_probe_providers.dart';

class _Gateway implements TrashProbeGateway {
  var value = const TrashProbeSnapshot(
    TrashProbeStatus.ready,
    canRequest: true,
    verified: true,
  );
  var requests = 0;
  var reconciles = 0;
  Completer<TrashProbeSnapshot>? pending;
  @override
  Future<TrashProbeSnapshot> snapshot() async => value;
  @override
  Future<TrashProbeSnapshot> requestPermission() async => value;
  @override
  Future<TrashProbeSnapshot> reconcile() async {
    reconciles++;
    return value;
  }

  @override
  Future<TrashProbeSnapshot> requestTrash({
    required String operationId,
    required bool confirmed,
  }) {
    expect(confirmed, isTrue);
    expect(operationId, startsWith('eng06-'));
    requests++;
    return pending?.future ?? Future.value(value);
  }
}

void main() {
  Future<void> pump(WidgetTester tester, _Gateway gateway) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [trashProbeGatewayProvider.overrideWithValue(gateway)],
        child: const MaterialApp(home: TrashProbeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('opening and cancelling review never calls native trash', (
    tester,
  ) async {
    final gateway = _Gateway();
    await pump(tester, gateway);
    expect(gateway.requests, 0);
    await tester.tap(find.text('Review fixture trash request'));
    await tester.pumpAndSettle();
    expect(gateway.requests, 0);
    await tester.tap(find.text('Keep fixture'));
    await tester.pumpAndSettle();
    expect(gateway.requests, 0);
  });

  testWidgets('confirmation submits once and blocks duplicate taps', (
    tester,
  ) async {
    final gateway = _Gateway()..pending = Completer();
    await pump(tester, gateway);
    await tester.tap(find.text('Review fixture trash request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm fixture trash request'));
    await tester.pump();
    await tester.tap(find.text('Review fixture trash request'));
    await tester.pump();
    expect(gateway.requests, 1);
    gateway.pending!.complete(
      const TrashProbeSnapshot(
        TrashProbeStatus.cancelled,
        canRequest: true,
        verified: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Status: cancelled'), findsOneWidget);
  });

  testWidgets('unknown blocks retry while reconcile is read only', (
    tester,
  ) async {
    final gateway = _Gateway()
      ..value = const TrashProbeSnapshot(TrashProbeStatus.unknown);
    await pump(tester, gateway);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Review fixture trash request'),
    );
    expect(button.onPressed, isNull);
    await tester.tap(find.text('Reconcile without retry'));
    await tester.pumpAndSettle();
    expect(gateway.requests, 0);
    expect(gateway.reconciles, 1);
    expect(find.text('Status: unknown'), findsOneWidget);
  });
}
