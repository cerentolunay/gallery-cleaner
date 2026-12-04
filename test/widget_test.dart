import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/gallery_cleaner_app.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/gallery/data/fake_gallery_preview_source.dart';
import 'package:gallery_cleaner/features/gallery/gallery_preview_providers.dart';
import 'package:gallery_cleaner/main.dart' as app;

void main() {
  testWidgets('the app entry point shows the sample gallery', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.text('Gallery Cleaner'), findsOneWidget);
    expect(find.text('Sample photos: 3'), findsOneWidget);
  });

  testWidgets('shows a photo count from the overridden source', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryPreviewSourceProvider.overrideWithValue(
            const FakeGalleryPreviewSource(Success(7)),
          ),
        ],
        child: const GalleryCleanerApp(),
      ),
    );

    expect(find.text('Sample photos: 7'), findsOneWidget);
    expect(find.text('Sample photos: 3'), findsNothing);
  });

  testWidgets('shows an unavailable state from the source', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryPreviewSourceProvider.overrideWithValue(
            const FakeGalleryPreviewSource(Failed(Failure.galleryUnavailable)),
          ),
        ],
        child: const GalleryCleanerApp(),
      ),
    );

    expect(find.text('Sample gallery unavailable'), findsOneWidget);
    expect(find.textContaining('Sample photos:'), findsNothing);
  });
}
