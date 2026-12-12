import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/clock.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/resume_session.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_resume_repository.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_review_repository.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_session_results_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_results_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'package:gallery_cleaner/infrastructure/database/snapshot_staging_database.dart';

import '../features/cleaning/support/session_test_gallery.dart';
import '../features/gallery/support/fake_gallery_permission_gateway.dart';

const _count = 50000;
const _phase = String.fromEnvironment('PERF_PHASE', defaultValue: 'baseline');

void main() {
  test(
    '50k metadata snapshot stays paged through review, resume and history',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      final staging = SnapshotStagingDatabase(NativeDatabase.memory());
      final gallery = _MetadataGallery();
      final clock = _PerformanceClock();
      addTearDown(() async {
        await staging.close();
        await database.close();
        await gallery.source.changes.close();
      });
      final sessions = DriftSessionRepository(
        database: database,
        staging: staging,
        gallery: gallery,
        clock: clock,
        newId: () => 'performance-fixed-snapshot',
      );
      var prepared = 0;
      final snapshotWatch = Stopwatch()..start();
      final session = _value(
        await sessions.start(
          GalleryFilter(),
          onProgress: (count) {
            expect(count, greaterThanOrEqualTo(prepared));
            expect(count - prepared, lessThanOrEqualTo(50));
            prepared = count;
          },
        ),
      );
      snapshotWatch.stop();
      expect(prepared, _count);
      expect(gallery.source.pageCalls, 1000);
      expect(gallery.source.maxRequested, 50);
      expect(gallery.source.maxReturned, 50);
      expect(gallery.source.pages, isEmpty);
      final aggregate = await database
          .customSelect(
            'SELECT COUNT(*) AS n,COUNT(DISTINCT media_id) AS unique_n,MIN(ordinal) AS first_n,MAX(ordinal) AS last_n FROM session_item',
          )
          .getSingle();
      expect(
        [
          aggregate.read<int>('n'),
          aggregate.read<int>('unique_n'),
          aggregate.read<int>('first_n'),
          aggregate.read<int>('last_n'),
        ],
        [_count, _count, 0, _count - 1],
      );
      expect(
        (await staging
                .customSelect('SELECT COUNT(*) AS n FROM snapshot_staging_item')
                .getSingle())
            .read<int>('n'),
        0,
      );
      final position = _value(await sessions.position(session.id))!;
      expect(position.current!.id, sessionFixturePhoto(0).id);
      expect(position.ordinal, 0);
      expect(position.total, _count);
      expect(
        _value(
          await sessions.transition(
            session.id,
            SessionTransition.pause,
            expectedRevision: position.session.revision,
          ),
        ).status,
        CleaningSessionStatus.paused,
      );
      // New library entries cannot enter an existing immutable session. Resolve
      // is O(1) synthetic metadata so this measurement excludes a fake's linear
      // search overhead. No original photos or thumbnails exist.
      gallery.source.count += 100;
      final permission = FakeGalleryPermissionGateway()
        ..access = accessFor(PermissionState.authorized);
      final resumeWatch = Stopwatch()..start();
      final resumed = _value(
        await ResumeSession(
          repository: DriftResumeRepository(database: database, clock: clock),
          gallery: gallery,
          permissions: permission,
        )(session.id, isCurrent: () => true),
      );
      resumeWatch.stop();
      expect(resumed.position.ordinal, 0);
      expect(resumed.position.total, _count);
      expect(resumed.skipped, 0);
      expect(gallery.source.pageCalls, 1000);
      expect(gallery.resolves, 1);
      expect(permission.requestCalls, 0);
      expect((await database.select(database.decisionEvents).get()), isEmpty);
      await database.transaction(() async {
        await database.customStatement(
          "UPDATE session_item SET decision='candidate'",
        );
        await database.customStatement(
          "UPDATE cleaning_session SET status='review',cursor=NULL,revision=revision+1",
        );
      });
      final review = DriftReviewRepository(
        database: database,
        gallery: gallery,
        clock: clock,
      );
      var after = -1, total = 0, reviewPages = 0, maxReviewPage = 0;
      int? revision;
      final pagingWatch = Stopwatch()..start();
      while (true) {
        final page = _value(
          await review.page((
            sessionId: session.id,
            after: after,
            revision: revision,
          )),
        );
        revision ??= page.revision;
        expect(page.revision, revision);
        expect(page.count, _count);
        expect(page.items.length, lessThanOrEqualTo(50));
        maxReviewPage = page.items.length > maxReviewPage
            ? page.items.length
            : maxReviewPage;
        for (final item in page.items) {
          expect(item.ordinal, total);
          expect(item.media.id, sessionFixturePhoto(total).id);
          total++;
        }
        reviewPages++;
        if (page.nextAfter == null) break;
        expect(page.items, isNotEmpty);
        after = page.items.last.ordinal;
      }
      pagingWatch.stop();
      expect(total, _count);
      expect(reviewPages, 1000);
      final results = DriftSessionResultsRepository(database);
      final summary = _value(await results.detail(session.id))!;
      expect(
        [
          summary.total,
          summary.candidates,
          summary.unreviewed,
          summary.success,
        ],
        [_count, _count, 0, 0],
      );
      // Empty completed sessions exercise bounded history keysets independently
      // of the still-open large review session.
      for (var index = 0; index < 25; index++) {
        await database.customStatement(
          "INSERT INTO cleaning_session(id,status,filter_json,created_at,updated_at) VALUES (?,'completed','{}',0,0)",
          ['history-performance-${index.toString().padLeft(2, '0')}'],
        );
      }
      var historyCount = 0, historyPages = 0;
      SessionHistoryCursor? cursor;
      final historyWatch = Stopwatch()..start();
      do {
        final page = _value(await results.history(after: cursor));
        expect(page.items.length, lessThanOrEqualTo(20));
        historyCount += page.items.length;
        historyPages++;
        cursor = page.next;
      } while (cursor != null);
      historyWatch.stop();
      expect(historyCount, 25);
      expect(historyPages, 2);
      expect(await database.select(database.trashOperations).get(), isEmpty);
      expect(gallery.source.forbiddenCalls, 0);
      expect(gallery.thumbnails, 0);
      expect(
        await database.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      _report({
        'scenario': 'metadata_snapshot_review_resume_history',
        'metadataCount': _count,
        'sourcePages': gallery.source.pageCalls,
        'maxSourcePage': gallery.source.maxReturned,
        'reviewPages': reviewPages,
        'maxReviewPage': maxReviewPage,
        'historySessions': historyCount,
        'historyPages': historyPages,
        'snapshotMicros': snapshotWatch.elapsedMicroseconds,
        'resumeMicros': resumeWatch.elapsedMicroseconds,
        'reviewPagingMicros': pagingWatch.elapsedMicroseconds,
        'historyMicros': historyWatch.elapsedMicroseconds,
      });
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    '500 batches and 50k receipts measure production result aggregation',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final seedWatch = Stopwatch()..start();
      await _seedReceiptBenchmark(database);
      seedWatch.stop();
      final repository = DriftSessionResultsRepository(database);
      final detailSamples = <int>[], historySamples = <int>[];
      for (var sample = 0; sample < 3; sample++) {
        final detailWatch = Stopwatch()..start();
        final detail = _value(await repository.detail('performance-receipts'))!;
        detailWatch.stop();
        detailSamples.add(detailWatch.elapsedMicroseconds);
        expect(detail.journalUnrecognized, isFalse);
        expect(detail.hasOperations, isTrue);
        expect(
          [
            detail.total,
            detail.candidates,
            detail.success,
            detail.failed,
            detail.unknown,
            detail.notRequested,
          ],
          [_count, _count, _count, 0, 0, 0],
        );
        expect(detail.knownBytes, 45000 * 4096);
        expect(detail.unknownSizes, 5000);
        final historyWatch = Stopwatch()..start();
        final history = _value(await repository.history());
        historyWatch.stop();
        historySamples.add(historyWatch.elapsedMicroseconds);
        expect(history.items, hasLength(1));
        expect(history.items.single.success, _count);
      }
      // Deterministic isolated model of the pre-optimization receipts.any loop.
      // This intentionally materializes 50k small integers for this benchmark;
      // it is NOT a claim that result aggregation has bounded constant memory.
      final receiptBatches = List<int>.generate(
        _count,
        (index) => index ~/ 100,
        growable: false,
      );
      var comparisons = 0;
      final membershipWatch = Stopwatch()..start();
      for (var batch = 0; batch < 500; batch++) {
        expect(
          receiptBatches.any((receipt) {
            comparisons++;
            return receipt == batch;
          }),
          isTrue,
        );
      }
      membershipWatch.stop();
      expect(comparisons, 12475500);
      final indexedWatch = Stopwatch()..start();
      final membership = receiptBatches.toSet();
      for (var batch = 0; batch < 500; batch++) {
        expect(membership.contains(batch), isTrue);
      }
      indexedWatch.stop();
      expect(membership.length, 500);
      expect(
        (await database
                .customSelect('SELECT COUNT(*) AS n FROM trash_operation')
                .getSingle())
            .read<int>('n'),
        501,
      );
      expect(
        (await database
                .customSelect('SELECT COUNT(*) AS n FROM trash_item')
                .getSingle())
            .read<int>('n'),
        _count,
      );
      expect(
        await database.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      _report({
        'scenario': 'session_results_500_batches_50k_receipts',
        'metadataCount': _count,
        'batchCount': 500,
        'receiptCount': _count,
        'seedMicros': seedWatch.elapsedMicroseconds,
        'detailMicros': detailSamples,
        'historyMicros': historySamples,
        'isolatedBaselineMembershipComparisons': comparisons,
        'isolatedBaselineMembershipMicros': membershipWatch.elapsedMicroseconds,
        'isolatedIndexedMembershipOperations': _count + 500,
        'isolatedIndexedMembershipMicros': indexedWatch.elapsedMicroseconds,
      });
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}

Future<void> _seedReceiptBenchmark(
  AppDatabase database,
) => database.transaction(() async {
  const root = 't1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  await database.customStatement(
    "INSERT INTO cleaning_session(id,status,filter_json,created_at,updated_at) VALUES ('performance-receipts','completed','{}',0,0)",
  );
  await database.customStatement(
    'WITH RECURSIVE numbers(n) AS (VALUES(0) UNION ALL SELECT n+1 FROM numbers WHERE n<49999) '
    'INSERT INTO media_ref(id,platform,native_id,volume,bytes,favorite,last_seen_at) '
    "SELECT printf('benchmark-%05d',n),'android',CAST(900000+n AS TEXT),'external',CASE WHEN n%10=0 THEN NULL ELSE 4096 END,0,0 FROM numbers",
  );
  await database.customStatement(
    'WITH RECURSIVE numbers(n) AS (VALUES(0) UNION ALL SELECT n+1 FROM numbers WHERE n<49999) '
    "INSERT INTO session_item(session_id,media_id,ordinal,decision) SELECT 'performance-receipts',printf('benchmark-%05d',n),n,'candidate' FROM numbers",
  );
  await database.customStatement(
    "INSERT INTO trash_operation(id,session_id,state,requested_at,finished_at) VALUES (?,'performance-receipts','SUCCESS',0,0)",
    [root],
  );
  await database.customStatement(
    'WITH RECURSIVE numbers(n) AS (VALUES(0) UNION ALL SELECT n+1 FROM numbers WHERE n<499) '
    "INSERT INTO trash_operation(id,session_id,state,requested_at,finished_at) SELECT ?||'.b'||printf('%08x',n),'performance-receipts','SUCCESS',0,0 FROM numbers",
    [root],
  );
  await database.customStatement(
    "INSERT INTO trash_item(operation_id,media_id,status,verified_at) SELECT ?||'.b'||printf('%08x',ordinal/100),media_id,'success',0 FROM session_item WHERE session_id='performance-receipts' ORDER BY ordinal",
    [root],
  );
});

T _value<T>(Result<T> result) {
  expect(result, isA<Success<T>>());
  return (result as Success<T>).value;
}

void _report(Map<String, Object> values) => stdout.writeln(
  jsonEncode({
    'benchmark': 'ENG-28',
    'phase': _phase,
    'hostOnly': true,
    ...values,
  }),
);

final class _PerformanceClock implements Clock {
  @override
  DateTime now() => sessionFixtureTime;
}

final class _MetadataGallery implements GalleryRepository {
  final source = SessionTestGallery(count: _count);
  int resolves = 0, thumbnails = 0;
  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) => source.pageAssets(filter: filter, cursor: cursor, limit: limit);
  @override
  Stream<void> observeChanges() => source.observeChanges();
  @override
  Future<Result<PermissionState>> permission() => source.permission();
  @override
  Future<Result<PermissionState>> requestPermission() =>
      source.requestPermission();
  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() => source.listAlbums();
  @override
  Future<Result<MediaRef?>> resolve(MediaId id) async {
    resolves++;
    final native = int.tryParse(id.nativeId);
    if (native == null) return const Success(null);
    final index = native - 900000;
    if (index < 0 ||
        index >= source.count ||
        sessionFixturePhoto(index).id != id) {
      return const Success(null);
    }
    return Success(sessionFixturePhoto(index));
  }

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) async {
    thumbnails++;
    throw StateError(
      'Performance metadata scenario has no original photos or thumbnails',
    );
  }
}
