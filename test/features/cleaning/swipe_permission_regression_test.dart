import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/theme.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_snapshot.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/swipe_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/photo_card.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import 'support/swipe_fixture.dart';
import 'swipe_screen_test.dart' as existing;
import '../gallery/support/fake_gallery_permission_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Uint8List image;
  setUpAll(() async => image = await swipeFixture(Colors.purple));

  for (final transition in ['permission regrant', 'library refresh']) {
    testWidgets(
      '$transition must not unlock the same photo while its callback is pending',
      (tester) async {
        final h = existing.Harness();
        h.gallery.preview = image;
        final pending = Completer<bool>();
        h.container = ProviderContainer(
          overrides: [
            undoTargetProvider.overrideWith((ref, id) async => null),
            swipePositionLookupProvider.overrideWithValue(
              (_) async => Success(existing.position()),
            ),
            galleryPermissionGatewayProvider.overrideWithValue(h.permissions),
            galleryRepositoryProvider.overrideWithValue(h.gallery),
          ],
        );
        addTearDown(() async {
          if (!pending.isCompleted) pending.complete(false);
          await tester.pumpAndSettle();
          await tester.pumpWidget(const SizedBox());
          h.container.dispose();
          await h.gallery.changes.close();
        });
        await h.container.read(galleryPermissionProvider.notifier).refresh();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: h.container,
            child: MaterialApp(
              theme: GalleryTheme.light,
              locale: const Locale('en'),
              localizationsDelegates:
                  GalleryLocalizations.localizationsDelegates,
              supportedLocales: GalleryLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: child!,
              ),
              home: SwipeScreen(
                sessionId: 'fixture-session',
                onBack: () {},
                onDecision: (position, decision) {
                  h.decisions.add(decision);
                  return pending.future;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await h.decode(tester);
        await tester.ensureVisible(find.text('Keep'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Keep'));
        await tester.pumpAndSettle();
        expect(h.decisions.length, 1);
        expect(pending.isCompleted, isFalse);

        if (transition == 'permission regrant') {
          h.permissions.access = accessFor(PermissionState.denied);
          await h.container.read(galleryPermissionProvider.notifier).refresh();
          await tester.pumpAndSettle();
          expect(find.byType(PhotoCard), findsNothing);
          h.permissions.access = accessFor(PermissionState.authorized);
          await h.container.read(galleryPermissionProvider.notifier).refresh();
        } else {
          h.gallery.changes.add(null);
        }
        await tester.pumpAndSettle();
        await h.decode(tester);
        final snapshot = h.container
            .read(swipeSnapshotProvider('fixture-session'))
            .asData!
            .value!;
        expect(snapshot.position.session.id, 'fixture-session');
        expect(snapshot.position.session.revision, 2);
        expect(snapshot.position.ordinal, 1);
        expect(snapshot.position.current!.id, existing.photoId);
        expect(snapshot.photo!.id, existing.photoId);
        expect(pending.isCompleted, isFalse);
        await tester.ensureVisible(find.text('Keep'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Keep'), warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(
          h.decisions.length,
          1,
          reason:
              'The original decision is still pending for this same '
              'session/photo/revision; rebuilding the preview must not send '
              'a second callback.',
        );
      },
    );
  }
}
