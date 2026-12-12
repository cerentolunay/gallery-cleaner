import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/app/database_providers.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/swipe_controller.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/cleaning/session_providers.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/features/gallery/gallery_permission_providers.dart';
import 'package:gallery_cleaner/features/gallery/gallery_repository_providers.dart';
import '../gallery/support/fake_gallery_permission_gateway.dart';
import 'support/decision_fixture.dart';
import 'review_repository_test.dart'
    show
        firstReview,
        reviewCommand,
        reviewRepository,
        seedReview,
        reviewFixtureId;

void main() {
  test(
    'partial session enters review and back resumes exact undecided cursor',
    () async {
      final f = DecisionFixture();
      final permissions = FakeGalleryPermissionGateway()
        ..access = accessFor(PermissionState.authorized);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(f.db),
          sessionRepositoryProvider.overrideWithValue(f.sessions),
          galleryRepositoryProvider.overrideWithValue(f.gallery),
          galleryPermissionGatewayProvider.overrideWithValue(permissions),
        ],
      );
      try {
        final position = await f.start();
        await f.repository.record(
          f.command(position, decision: SwipeDecision.candidate),
          isCurrent: () => true,
        );
        await container.read(galleryPermissionProvider.notifier).refresh();
        final controller = container.read(swipeControllerProvider.notifier);
        final review = await controller.openReview(reviewFixtureId);
        expect(review!.status, CleaningSessionStatus.review);
        expect(review.cursor, 1);
        expect((await firstReview(f)).count, 1);
        final returned = await controller.leaveReview(reviewFixtureId);
        expect(returned!.status, CleaningSessionStatus.active);
        expect(returned.cursor, 1);
        final repeatedBack = await controller.leaveReview(reviewFixtureId);
        expect(repeatedBack!.revision, returned.revision);
        expect(repeatedBack.cursor, 1);
        expect((await f.position()).ordinal, 1);
        expect(await f.count('decision_event'), 1);
        expect(await f.count('trash_operation'), 0);
        // A partial cursor must not reactivate editing when native history exists.
        await controller.openReview(reviewFixtureId);
        await f.db.customStatement(
          "INSERT INTO trash_operation (id, session_id, state, requested_at, finished_at) VALUES ('synthetic-finished', ?, 'success', 0, 1)",
          [reviewFixtureId],
        );
        final blockedBack = await controller.leaveReview(reviewFixtureId);
        expect(blockedBack!.status, CleaningSessionStatus.review);
        expect(blockedBack.cursor, 1);
      } finally {
        container.dispose();
        await f.close();
      }
    },
  );

  test(
    'review clear receipt and decisions survive SQLite close/reopen',
    () async {
      final directory = await Directory.systemTemp.createTemp('eng18-fixture-');
      final file = File('${directory.path}/review.sqlite');
      var f = DecisionFixture(executor: NativeDatabase(file));
      try {
        await seedReview(f);
        final page = await firstReview(f);
        final command = reviewCommand(page, clear: true);
        expect(
          await reviewRepository(f).edit(command, isCurrent: () => true),
          isA<Success<ReviewReceipt>>(),
        );
        await f.close();
        f = DecisionFixture(executor: NativeDatabase(file));
        expect((await firstReview(f)).count, 0);
        expect(
          await reviewRepository(f).edit(command, isCurrent: () => false),
          isA<Success<ReviewReceipt>>(),
        );
        expect(await f.count('decision_event'), 6);
        expect((await f.position()).session.revision, 4);
      } finally {
        await f.close();
        expect(
          directory.absolute.path.toLowerCase().startsWith(
            Directory.systemTemp.absolute.path.toLowerCase(),
          ),
          isTrue,
        );
        await directory.delete(recursive: true);
      }
    },
  );

  test('unfinished operation in another session blocks this review', () async {
    final f = DecisionFixture();
    try {
      await seedReview(f);
      await f.db.customStatement(
        "INSERT INTO cleaning_session (id, filter_json, status, created_at, updated_at, revision) VALUES ('synthetic-other', '{}', 'executing', 0, 0, 0)",
      );
      await f.db.customStatement(
        "INSERT INTO trash_operation (id, session_id, state, requested_at) VALUES ('synthetic-pending', 'synthetic-other', 'requested', 0)",
      );
      final page = await firstReview(f);
      expect(page.blocked, isTrue);
      expect(
        await reviewRepository(
          f,
        ).edit(reviewCommand(page), isCurrent: () => true),
        isA<Failed<ReviewReceipt>>().having(
          (e) => e.failure,
          'failure',
          Failure.busy,
        ),
      );
      expect(
        await reviewRepository(
          f,
        ).prepare(reviewFixtureId, page.revision, isCurrent: () => true),
        isA<Failed<ReviewSelection>>(),
      );
      expect(await f.count('decision_event'), 3);
    } finally {
      await f.close();
    }
  });
}
