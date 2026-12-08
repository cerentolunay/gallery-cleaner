import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_permission_gateway.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/presentation/gallery_permission_gate.dart';
import 'package:gallery_cleaner/features/gallery/presentation/gallery_permission_probe_screen.dart';

import 'support/fake_gallery_permission_gateway.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    FakeGalleryPermissionGateway gateway, {
    Widget child = const GalleryPermissionProbeScreen(),
    double textScale = 1,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryPermissionGatewayProvider.overrideWithValue(gateway),
        ],
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: child,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final permission in PermissionState.values.where(
    (p) => p != PermissionState.loading,
  )) {
    testWidgets('gate renders ${permission.name} without opening system UI', (
      tester,
    ) async {
      final gateway = FakeGalleryPermissionGateway()
        ..access = accessFor(permission);
      await pump(tester, gateway);
      expect(find.text('Permission: ${permission.name}'), findsOneWidget);
      expect(
        find.text('Synthetic access marker'),
        permission == PermissionState.authorized ||
                permission == PermissionState.limited
            ? findsOneWidget
            : findsNothing,
      );
      if (permission == PermissionState.limited) {
        expect(
          find.text('Limited access: selected photos only.'),
          findsOneWidget,
        );
        expect(find.text('Full photo permission granted.'), findsNothing);
      }
      expect(gateway.requestCalls, 0);
      expect(gateway.settingsCalls, 0);
      expect(gateway.manageCalls, 0);
    });
  }

  testWidgets('explicit request is single flight and has no automatic retry', (
    tester,
  ) async {
    final gateway = FakeGalleryPermissionGateway();
    await pump(tester, gateway);
    final pending = Completer<Result<GalleryPermissionAccess>>();
    gateway.requestResult = pending.future;
    await tester.tap(find.text('Request photo access'));
    await tester.pump();
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Request photo access'),
    );
    expect(button.onPressed, isNull);
    expect(find.text('Synthetic access marker'), findsNothing);
    pending.complete(Success(accessFor(PermissionState.denied)));
    await tester.pumpAndSettle();
    expect(gateway.requestCalls, 1);
    expect(find.text('Permission: denied'), findsOneWidget);
  });

  testWidgets('settings return with revoked permission removes access marker', (
    tester,
  ) async {
    final gateway = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    await pump(tester, gateway);
    expect(find.text('Synthetic access marker'), findsOneWidget);
    final pending = Completer<Result<void>>();
    gateway.settingsResult = pending.future;
    await tester.tap(find.text('Open app settings'));
    await tester.pump();
    expect(find.text('Synthetic access marker'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    gateway.access = accessFor(PermissionState.denied);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    pending.complete(const Success(null));
    await tester.pumpAndSettle();
    expect(find.text('Permission: denied'), findsOneWidget);
    expect(find.text('Synthetic access marker'), findsNothing);
    expect(gateway.settingsCalls, 1);
    expect(gateway.requestCalls, 0);
  });

  testWidgets('late media child never reappears after permission revocation', (
    tester,
  ) async {
    final gateway = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    final oldPhoto = Completer<String>();
    await pump(
      tester,
      gateway,
      child: GalleryPermissionGate(
        accessibleBuilder: (_, _) => FutureBuilder<String>(
          future: oldPhoto.future,
          builder: (_, snapshot) => Text(snapshot.data ?? 'Synthetic load'),
        ),
        blockedBuilder: (_, _) => const Text('Permission blocked'),
      ),
    );
    expect(find.text('Synthetic load'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('Synthetic load'), findsNothing);
    gateway.access = accessFor(PermissionState.denied);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    oldPhoto.complete('STALE SYNTHETIC FIXTURE');
    await tester.pumpAndSettle();
    expect(find.text('Permission blocked'), findsOneWidget);
    expect(find.text('STALE SYNTHETIC FIXTURE'), findsNothing);
  });

  testWidgets('remount starts closed until a fresh grant has been checked', (
    tester,
  ) async {
    final gateway = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    await pump(tester, gateway);
    expect(find.text('Synthetic access marker'), findsOneWidget);
    // Keep the same ProviderScope alive while the gate leaves the tree.
    final pending = Completer<Result<GalleryPermissionAccess>>();
    gateway.checks.add(pending.future);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryPermissionGatewayProvider.overrideWithValue(gateway),
        ],
        child: const MaterialApp(home: SizedBox.shrink()),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryPermissionGatewayProvider.overrideWithValue(gateway),
        ],
        child: const MaterialApp(home: GalleryPermissionProbeScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Synthetic access marker'), findsNothing);
    pending.complete(Success(accessFor(PermissionState.denied)));
    await tester.pumpAndSettle();
    expect(find.text('Permission: denied'), findsOneWidget);
  });

  testWidgets('errors fail closed and expose safe refresh', (tester) async {
    final gateway = FakeGalleryPermissionGateway()..throwOnCheck = true;
    await pump(tester, gateway);
    expect(find.text('Synthetic access marker'), findsNothing);
    expect(
      find.text('Permission operation unavailable: checkFailed'),
      findsOneWidget,
    );
    expect(find.textContaining('private-native-detail'), findsNothing);
    gateway.throwOnCheck = false;
    await tester.tap(find.text('Refresh permission'));
    await tester.pumpAndSettle();
    expect(find.text('Permission: denied'), findsOneWidget);
    expect(gateway.requestCalls, 0);
  });

  testWidgets('small screen with large text has no overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    try {
      final gateway = FakeGalleryPermissionGateway()
        ..access = accessFor(PermissionState.limited);
      await pump(tester, gateway, textScale: 2);
      expect(gateway.checkCalls, 1);
      await tester.scrollUntilVisible(
        find.text('Limited access: selected photos only.'),
        200,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('Limited access: selected photos only.'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.widgetWithText(OutlinedButton, 'Manage selected photos'),
        200,
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Manage selected photos'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
  });
}
