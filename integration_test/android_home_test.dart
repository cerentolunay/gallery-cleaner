import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/app/router.dart';
import 'package:gallery_cleaner/features/cleaning/application/recent_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/presentation/filter_screen.dart';
import 'package:gallery_cleaner/features/home/presentation/home_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/swipe_screen.dart';
import 'package:gallery_cleaner/features/cleaning/presentation/widgets/photo_card.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'package:gallery_cleaner/l10n/gallery_localizations.dart';

import 'android_filter_test.dart' as fixtures;

Future<String?> parentId(AppDatabase db, MediaRef photo) async {
  final row = await db
      .customSelect(
        'SELECT id FROM media_ref WHERE platform=? AND volume=? AND native_id=?',
        variables: [
          Variable.withString(photo.id.platform.name),
          Variable.withString(photo.id.volume),
          Variable.withString(photo.id.nativeId),
        ],
      )
      .getSingleOrNull();
  return row?.read<String>('id');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;
  for (final locale in ['en', 'tr']) {
    testWidgets(
      'Home real fixture snapshot, pause and resume ($locale)',
      (tester) async {
        // This helper refuses missing/ambiguous fixture albums. It never falls
        // back to all gallery photos and only requests the user's existing grant.
        final photos = await fixtures.openFixtureFilter(
          tester,
          locale: locale,
          dark: locale == 'tr',
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(FilterScreen)),
        );
        final db = container.read(appDatabaseProvider);
        final newParents = <MediaRef>[];
        for (final photo in photos) {
          if (await parentId(db, photo) == null) newParents.add(photo);
        }
        String? createdId;
        try {
          await fixtures.apply(tester, photos.length);
          final filterCopy = fixtures.copy(tester);
          await fixtures.reveal(tester, find.text(filterCopy.commonContinue));
          await tester.tap(find.text(filterCopy.commonContinue));
          await fixtures.settle(tester);
          createdId = container.read(recentSessionProvider)?.id;
          expect(
            createdId != null,
            isTrue,
            reason: 'The fixture snapshot must commit',
          );
          final router = container.read(appRouterProvider);
          expect(router.state.uri.path.startsWith('/session/'), isTrue);
          expect(find.byType(SwipeScreen), findsOneWidget);
          expect(
            find.bySemanticsLabel(filterCopy.sessionProgress(1, photos.length)),
            findsOneWidget,
          );
          await fixtures.reveal(tester, find.byType(PhotoCard));
          expect(find.byType(Image), findsOneWidget);
          expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
          expect(
            tester.widget<PhotoCard>(find.byType(PhotoCard)).onDecision,
            isNotNull,
          );
          final goHome = filterCopy.goHome;
          await fixtures.reveal(tester, find.byTooltip(goHome));
          await tester.tap(find.byTooltip(goHome));
          await fixtures.settle(tester);
          expect(router.state.uri.path, '/home');
          final home = tester.element(find.byType(HomeScreen));
          final copy = GalleryLocalizations.of(home);
          if (const bool.fromEnvironment('EXPECT_LARGE_TEXT')) {
            expect(
              MediaQuery.textScalerOf(home).scale(10),
              greaterThanOrEqualTo(19.9),
            );
          }
          if (const bool.fromEnvironment('EXPECT_LANDSCAPE')) {
            final size = MediaQuery.sizeOf(home);
            expect(size.width, greaterThan(size.height));
          }
          expect(find.text(copy.homePaused), findsOneWidget);
          expect(
            find.textContaining(copy.homePhotoCount(photos.length)),
            findsOneWidget,
          );
          expect(
            find.textContaining(copy.homePosition(1, photos.length)),
            findsOneWidget,
          );
          expect(
            find.text(copy.homeSelectedAlbum),
            findsNothing,
          ); // part of the descriptive block
          final position = await container
              .read(sessionControllerProvider)
              .position(createdId!);
          // The UI has already validated the persisted projection. Verify that
          // no decision/native operation was produced by pausing or resuming.
          expect(position, isA<Success<SessionPosition?>>());
          final saved = (position as Success<SessionPosition?>).value;
          expect(saved?.session.status, CleaningSessionStatus.paused);
          expect(saved?.total, photos.length);
          expect(saved?.ordinal, 0);
          for (final table in ['decision_event', 'trash_operation']) {
            final count = await db
                .customSelect(
                  'SELECT COUNT(*) AS n FROM $table WHERE session_id=?',
                  variables: [Variable.withString(createdId)],
                )
                .getSingle();
            expect(count.read<int>('n'), 0);
          }
          await fixtures.reveal(tester, find.text(copy.sessionResume));
          await tester.tap(find.text(copy.sessionResume));
          await fixtures.settle(tester);
          expect(router.state.uri.path.startsWith('/session/'), isTrue);
          await fixtures.reveal(tester, find.byTooltip(goHome));
          await tester.tap(find.byTooltip(goHome));
          await fixtures.settle(tester);
          expect(router.state.uri.path, '/home');
          expect(find.text(copy.homePaused), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          // Only this run's session and newly inserted synthetic-fixture parents.
          // Existing parents, other sessions, gallery files and trash are kept.
          createdId ??= container.read(recentSessionProvider)?.id;
          if (createdId != null) {
            await db.transaction(() async {
              await db.customStatement(
                'DELETE FROM session_item WHERE session_id=?',
                [createdId],
              );
              await db.customStatement(
                'DELETE FROM cleaning_session WHERE id=?',
                [createdId],
              );
              for (final photo in newParents) {
                final id = await parentId(db, photo);
                if (id != null) {
                  await db.customStatement('DELETE FROM media_ref WHERE id=?', [
                    id,
                  ]);
                }
              }
            });
            final remaining = await db
                .customSelect(
                  'SELECT COUNT(*) AS n FROM cleaning_session WHERE id=?',
                  variables: [Variable.withString(createdId)],
                )
                .getSingle();
            expect(remaining.read<int>('n'), 0);
            expect(
              await db.customSelect('PRAGMA foreign_key_check').get(),
              isEmpty,
            );
          }
        }
        binding.reportData = {
          ...?binding.reportData,
          'home-$locale': {
            'fixtureCount': photos.length,
            'snapshot': true,
            'pauseResume': true,
            'fixtureCleaned': true,
            'nativeTrashRequested': false,
          },
        };
      },
      skip: !Platform.isAndroid,
    );
  }
}
