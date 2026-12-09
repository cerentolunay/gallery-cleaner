import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/application/gallery_controller.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/features/gallery/presentation/gallery_repository_probe_screen.dart';

import 'support/controlled_gallery_repository.dart';
import 'support/fake_gallery_permission_gateway.dart';

void main() {
  late ProviderContainer container;
  late ControlledGalleryRepository repository;
  late FakeGalleryPermissionGateway permissions;
  late GalleryFilter filter;
  setUp(() {
    permissions = FakeGalleryPermissionGateway()
      ..access = accessFor(PermissionState.authorized);
    repository = ControlledGalleryRepository();
    filter = GalleryFilter();
    container = ProviderContainer(
      overrides: [
        galleryPermissionGatewayProvider.overrideWithValue(permissions),
        galleryRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await repository.changes.close();
  });
  Future<void> show(WidgetTester tester) async {
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(body: GalleryRepositoryView(filter: filter)),
        ),
      ),
    );
  }

  testWidgets('loading has no old photo, empty has an explicit state', (
    tester,
  ) async {
    final response = Completer<Result<AssetPage>>();
    repository.pages.add(response.future);
    await show(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('No photos'), findsNothing);
    response.complete(Success(AssetPage(items: const [])));
    await tester.pumpAndSettle();
    expect(find.text('No photos'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('error has an explicit user-driven retry', (tester) async {
    repository.pages.add(
      Future.value(const Failed(Failure.galleryUnavailable)),
    );
    await show(tester);
    await tester.pumpAndSettle();
    expect(find.text('Gallery unavailable'), findsOneWidget);
    expect(repository.pageCalls, 1);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Photo 1'), findsOneWidget);
    expect(repository.pageCalls, 2);
  });

  testWidgets(
    'five synthetic photos render and missing preview/size remain explicit',
    (tester) async {
      final source =
          (await repository.fake.pageAssets(filter: filter, limit: 5)
                  as Success<AssetPage>)
              .value;
      repository.pages.add(
        Future.value(
          Success(
            AssetPage(
              items: [for (final photo in source.items) MediaRef(id: photo.id)],
            ),
          ),
        ),
      );
      await show(tester);
      await tester.pumpAndSettle();
      expect(find.text('Photo 1'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Photo 5'), 150);
      expect(find.text('Photo 5'), findsOneWidget);
      expect(find.byIcon(Icons.photo_outlined), findsWidgets);
      expect(find.textContaining('Size: unknown'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('permission revocation removes visible photos', (tester) async {
    await show(tester);
    await tester.pumpAndSettle();
    expect(find.text('Photo 1'), findsOneWidget);
    permissions.access = accessFor(PermissionState.denied);
    await container.read(galleryPermissionProvider.notifier).refresh();
    await tester.pumpAndSettle();
    expect(find.text('Photo 1'), findsNothing);
    expect(find.text('Photo access required'), findsOneWidget);
  });

  testWidgets('refresh displays loading rather than previous photos', (
    tester,
  ) async {
    await show(tester);
    await tester.pumpAndSettle();
    final response = Completer<Result<AssetPage>>();
    repository.pages.add(response.future);
    container.invalidate(galleryControllerProvider(filter));
    await tester.pump();
    expect(find.text('Photo 1'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    response.complete(Success(AssetPage(items: const [])));
    await tester.pumpAndSettle();
  });
  testWidgets('metadata separators render as Unicode rather than mojibake', (
    tester,
  ) async {
    final example =
        (await repository.fake.pageAssets(filter: filter, limit: 1)
                as Success<AssetPage>)
            .value
            .items
            .first;
    repository.pages.add(
      Future.value(
        Success(
          AssetPage(items: [MediaRef(id: example.id, width: 256, height: 256)]),
        ),
      ),
    );
    await show(tester);
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        '256 \u00d7 256 \u00b7 Size: unknown \u00b7 Favorite: unknown',
      ),
      findsOneWidget,
    );
  });
}
