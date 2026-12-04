import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_probe_source.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_probe_providers.dart';
import 'package:gallery_cleaner/features/gallery/presentation/android_gallery_probe_screen.dart';

final class _Source implements GalleryProbeSource {
  Result<GalleryProbeSnapshot> result = Success(
    GalleryProbeSnapshot(permission: PermissionState.denied),
  );
  final requests = <bool>[];
  Completer<Result<GalleryProbeSnapshot>>? pending;

  @override
  Future<Result<GalleryProbeSnapshot>> load({bool requestPermission = false}) {
    requests.add(requestPermission);
    return pending?.future ?? Future.value(result);
  }
}

void main() {
  Future<void> pump(WidgetTester tester, _Source source) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [galleryProbeSourceProvider.overrideWithValue(source)],
        child: const MaterialApp(home: AndroidGalleryProbeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('checks permission without opening a system prompt', (
    tester,
  ) async {
    final source = _Source();
    await pump(tester, source);
    expect(source.requests, [false]);
    expect(find.text('Permission: denied'), findsOneWidget);
    await tester.tap(find.text('Request photo access'));
    await tester.pumpAndSettle();
    expect(source.requests, [false, true]);
  });

  testWidgets('shows limited access and synthetic identity', (tester) async {
    final source = _Source()
      ..result = Success(
        GalleryProbeSnapshot(
          permission: PermissionState.limited,
          photos: [const GalleryProbePhoto(fixtureId: 'eng05_fixture_1.png')],
        ),
      );
    await pump(tester, source);
    expect(find.text('Permission: limited'), findsOneWidget);
    expect(find.text('Accessible fixtures: 1'), findsOneWidget);
    expect(find.text('eng05_fixture_1.png'), findsOneWidget);
    expect(find.textContaining('only selected photos'), findsOneWidget);
  });

  testWidgets('distinguishes empty authorized gallery', (tester) async {
    final source = _Source()
      ..result = Success(
        GalleryProbeSnapshot(permission: PermissionState.authorized),
      );
    await pump(tester, source);
    expect(find.text('Accessible fixtures: 0'), findsOneWidget);
    expect(find.textContaining('This is not access denial'), findsOneWidget);
  });

  testWidgets('shows safe failure and allows refresh', (tester) async {
    final source = _Source()..result = const Failed(Failure.galleryUnavailable);
    await pump(tester, source);
    expect(find.text('Gallery unavailable. Retry safely.'), findsOneWidget);
    source.result = Success(
      GalleryProbeSnapshot(permission: PermissionState.denied),
    );
    await tester.tap(find.text('Refresh permission and fixtures'));
    await tester.pumpAndSettle();
    expect(find.text('Permission: denied'), findsOneWidget);
  });

  testWidgets('disables duplicate requests and hides old records', (
    tester,
  ) async {
    final source = _Source()
      ..result = Success(
        GalleryProbeSnapshot(
          permission: PermissionState.authorized,
          photos: [const GalleryProbePhoto(fixtureId: 'eng05_fixture_1.png')],
        ),
      );
    await pump(tester, source);
    source.pending = Completer();
    await tester.tap(find.text('Request photo access'));
    await tester.pump();
    await tester.tap(find.text('Request photo access'));
    await tester.pump();
    expect(source.requests, [false, true]);
    expect(find.text('eng05_fixture_1.png'), findsNothing);
    source.pending!.complete(
      Success(GalleryProbeSnapshot(permission: PermissionState.denied)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Permission: denied'), findsOneWidget);
  });

  testWidgets('resume discards stale work and rechecks without prompt', (
    tester,
  ) async {
    final source = _Source();
    await pump(tester, source);
    final stale = Completer<Result<GalleryProbeSnapshot>>();
    source.pending = stale;
    await tester.tap(find.text('Request photo access'));
    await tester.pump();
    source.pending = null;
    source.result = Success(
      GalleryProbeSnapshot(permission: PermissionState.denied),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    stale.complete(
      Success(
        GalleryProbeSnapshot(
          permission: PermissionState.authorized,
          photos: [const GalleryProbePhoto(fixtureId: 'stale-fixture')],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Permission: denied'), findsOneWidget);
    expect(find.text('stale-fixture'), findsNothing);
    expect(source.requests.last, false);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
