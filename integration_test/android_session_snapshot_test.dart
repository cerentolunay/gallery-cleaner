import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show GeneratedDatabase, Variable;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/core/clock.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/application/session_controller.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_repository.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/features/gallery/domain/permission_state.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'package:gallery_cleaner/infrastructure/database/database_connection.dart';
import 'package:gallery_cleaner/infrastructure/database/snapshot_staging_database.dart';
import 'package:integration_test/integration_test.dart';

const _fixtureVolume = 'eng14_synthetic';

T value<T>(Result<T> result) {
  if (result is! Success<T>) throw StateError('Session operation unavailable');
  return result.value;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android persists a synthetic paged snapshot and cancels an unfinished one',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: Text('ENG-14 synthetic session verification')),
          ),
        ),
      );
      await tester.runAsync(() async {
        final run = 'eng14-synthetic-${DateTime.now().microsecondsSinceEpoch}';
        final fixtures = _fixtures('$run-snapshot');
        final cancelledFixtures = _fixtures('$run-cancelled');
        final leftover = _fixture('$run-leftover', 0);
        final laterPhoto = _fixture('$run-later', 0);
        final nativeIds = [
          for (final media in [
            ...fixtures,
            ...cancelledFixtures,
            leftover,
            laterPhoto,
          ])
            media.id.nativeId,
        ];
        final sessionIds = <String>[];
        var nextId = 0;
        String newId() => '$run-row-${nextId++}';
        late final CleaningSession saved;

        try {
          final database = AppDatabase(openAppDatabaseConnection());
          final staging = SnapshotStagingDatabase(
            openSnapshotStagingConnection(),
          );
          try {
            // Seed only our own abandoned draft row; existing staging rows are
            // left to the repository's normal recovery behavior.
            final ordinal =
                (await staging
                        .customSelect(
                          'SELECT COALESCE(MAX(ordinal), -1) + 1 AS ordinal '
                          'FROM snapshot_staging_item',
                        )
                        .getSingle())
                    .read<int>('ordinal');
            await staging.customStatement(
              'INSERT INTO snapshot_staging_item '
              '(ordinal,platform,native_id,volume) VALUES (?, ?, ?, ?)',
              [ordinal, 'android', leftover.id.nativeId, _fixtureVolume],
            );

            final gallery = _SyntheticGallery(_withPageOverlap(fixtures));
            final repository = DriftSessionRepository(
              database: database,
              staging: staging,
              gallery: gallery,
              clock: const _FixtureClock(),
              newId: newId,
            );
            final controller = SessionController(repository);
            final progress = <int>[];
            final filter = GalleryFilter(albumId: '$run-album');
            final created = value(
              await controller.start(filter, onProgress: progress.add),
            );
            sessionIds.add(created.id);
            expect(created.status, CleaningSessionStatus.active);
            expect(created.filter, filter);
            expect(gallery.pageCalls, greaterThanOrEqualTo(3));
            expect(progress.last, fixtures.length);

            final ordered = await database
                .customSelect(
                  'SELECT media_ref.native_id,session_item.ordinal '
                  'FROM session_item JOIN media_ref ON media_ref.id=media_id '
                  'WHERE session_id=? ORDER BY session_item.ordinal',
                  variables: [Variable.withString(created.id)],
                )
                .get();
            expect(
              ordered.map((row) => row.read<String>('native_id')).toList(),
              fixtures.map((media) => media.id.nativeId).toList(),
            );
            expect(
              ordered.map((row) => row.read<int>('ordinal')).toList(),
              List.generate(fixtures.length, (index) => index),
            );
            expect(
              await _fixtureRows(staging, 'snapshot_staging_item', nativeIds),
              0,
            );

            // Subsequent gallery additions do not become snapshot members.
            final pageCalls = gallery.pageCalls;
            gallery.source = [laterPhoto, ...gallery.source];
            final initialPosition = value(
              await controller.position(created.id),
            )!;
            expect(initialPosition.total, 123);
            expect(initialPosition.ordinal, 0);
            expect(initialPosition.current!.id, fixtures.first.id);
            expect(initialPosition.current!.capturedAt!.isUtc, isTrue);

            final paused = value(await controller.pause(created.id));
            expect(paused.status, CleaningSessionStatus.paused);
            final active = value(await controller.resume(created.id));
            expect(active.status, CleaningSessionStatus.active);
            final review = value(await controller.review(created.id));
            expect(review.status, CleaningSessionStatus.review);
            final resumedReview = value(await controller.resume(created.id));
            expect(resumedReview.status, CleaningSessionStatus.review);
            final returned = value(await controller.returnToActive(created.id));
            expect(returned.status, CleaningSessionStatus.active);
            saved = value(await controller.pause(created.id));
            expect(saved.status, CleaningSessionStatus.paused);
            expect(gallery.pageCalls, pageCalls);

            final sessionsBeforeCancel = await _sessionCount(database);
            final secondPageRequested = Completer<void>();
            final releaseSecondPage = Completer<void>();
            final cancelledGallery = _SyntheticGallery(
              _withPageOverlap(cancelledFixtures),
              secondPageRequested: secondPageRequested,
              releaseSecondPage: releaseSecondPage,
            );
            final cancelledRepository = DriftSessionRepository(
              database: database,
              staging: staging,
              gallery: cancelledGallery,
              clock: const _FixtureClock(),
              newId: newId,
            );
            final cancellation = SnapshotCancellation();
            final pending = cancelledRepository.start(
              GalleryFilter(albumId: '$run-cancelled-album'),
              cancellation: cancellation,
            );
            Result<CleaningSession>? cancelled;
            try {
              await secondPageRequested.future.timeout(
                const Duration(seconds: 30),
              );
              cancellation.cancel();
            } finally {
              cancellation.cancel();
              if (!releaseSecondPage.isCompleted) releaseSecondPage.complete();
              cancelled = await pending;
              if (cancelled is Success<CleaningSession>) {
                sessionIds.add(cancelled.value.id);
              }
            }
            expect(
              cancelled,
              isA<Failed<CleaningSession>>().having(
                (result) => result.failure,
                'failure',
                Failure.cancelled,
              ),
            );
            expect(await _sessionCount(database), sessionsBeforeCancel);
            expect(
              await _fixtureRows(
                database,
                'media_ref',
                cancelledFixtures.map((media) => media.id.nativeId).toList(),
              ),
              0,
            );
            expect(
              await _fixtureRows(staging, 'snapshot_staging_item', nativeIds),
              0,
            );
          } finally {
            try {
              await staging.close();
            } finally {
              await database.close();
            }
          }

          final reopened = AppDatabase(openAppDatabaseConnection());
          final reopenedStaging = SnapshotStagingDatabase(
            openSnapshotStagingConnection(),
          );
          try {
            final gallery = _SyntheticGallery([], rejectPagination: true);
            final repository = DriftSessionRepository(
              database: reopened,
              staging: reopenedStaging,
              gallery: gallery,
              clock: const _FixtureClock(),
              newId: newId,
            );
            final loaded = value(await repository.load(saved.id))!;
            final position = value(await repository.position(saved.id))!;
            expect(loaded.status, CleaningSessionStatus.paused);
            expect(loaded.revision, saved.revision);
            expect(loaded.filter, saved.filter);
            expect(loaded.cursor, saved.cursor);
            expect(position.session.revision, saved.revision);
            expect(position.total, 123);
            expect(position.ordinal, 0);
            expect(position.current!.id, fixtures.first.id);
            expect(gallery.pageCalls, 0);
            expect(
              (await reopened.customSelect('PRAGMA foreign_keys').getSingle())
                  .read<int>('foreign_keys'),
              1,
            );
            expect(
              await reopened.customSelect('PRAGMA foreign_key_check').get(),
              isEmpty,
            );
            binding.reportData = {
              'syntheticOnly': true,
              'snapshotItems': 123,
              'paged': true,
              'deduplicated': true,
              'stableOrder': true,
              'cancelledWithoutCommit': true,
              'stagingCleanup': true,
              'lifecycle': true,
              'reopened': true,
              'foreignKeys': true,
            };
          } finally {
            try {
              await reopenedStaging.close();
            } finally {
              await reopened.close();
            }
          }
        } finally {
          // Clean only exact session IDs and synthetic canonical media tuples.
          // No gallery API, file deletion, or table-wide product delete occurs.
          final cleanup = AppDatabase(openAppDatabaseConnection());
          final stagingCleanup = SnapshotStagingDatabase(
            openSnapshotStagingConnection(),
          );
          try {
            await cleanup.transaction(() async {
              for (final sessionId in sessionIds) {
                await cleanup.customStatement(
                  'DELETE FROM session_item WHERE session_id=?',
                  [sessionId],
                );
                await cleanup.customStatement(
                  'DELETE FROM cleaning_session WHERE id=?',
                  [sessionId],
                );
              }
              await _deleteFixtureMedia(cleanup, 'media_ref', nativeIds);
            });
            await _deleteFixtureMedia(
              stagingCleanup,
              'snapshot_staging_item',
              nativeIds,
            );
            for (final sessionId in sessionIds) {
              final remaining = await cleanup
                  .customSelect(
                    'SELECT COUNT(*) AS count FROM cleaning_session WHERE id=?',
                    variables: [Variable.withString(sessionId)],
                  )
                  .getSingle();
              expect(remaining.read<int>('count'), 0);
            }
            expect(await _fixtureRows(cleanup, 'media_ref', nativeIds), 0);
            expect(
              await _fixtureRows(
                stagingCleanup,
                'snapshot_staging_item',
                nativeIds,
              ),
              0,
            );
            binding.reportData = {
              ...?binding.reportData,
              'fixtureCleaned': true,
            };
          } finally {
            try {
              await stagingCleanup.close();
            } finally {
              await cleanup.close();
            }
          }
        }
      });
    },
    skip: !Platform.isAndroid,
  );
}

Future<int> _sessionCount(AppDatabase database) async =>
    (await database
            .customSelect('SELECT COUNT(*) AS count FROM cleaning_session')
            .getSingle())
        .read<int>('count');

Future<int> _fixtureRows(
  GeneratedDatabase database,
  String table,
  List<String> nativeIds,
) async =>
    (await database
            .customSelect(
              'SELECT COUNT(*) AS count FROM $table '
              'WHERE platform=? AND volume=? '
              'AND native_id IN (${List.filled(nativeIds.length, '?').join(',')})',
              variables: [
                Variable.withString('android'),
                Variable.withString(_fixtureVolume),
                ...nativeIds.map(Variable.withString),
              ],
            )
            .getSingle())
        .read<int>('count');

Future<void> _deleteFixtureMedia(
  GeneratedDatabase database,
  String table,
  List<String> nativeIds,
) => database.customStatement(
  'DELETE FROM $table WHERE platform=? AND volume=? '
  'AND native_id IN (${List.filled(nativeIds.length, '?').join(',')})',
  ['android', _fixtureVolume, ...nativeIds],
);

List<MediaRef> _fixtures(String prefix) =>
    List.generate(123, (index) => _fixture(prefix, index));

MediaRef _fixture(String prefix, int index) => MediaRef(
  id: MediaId(
    platform: MediaPlatform.android,
    nativeId: '$prefix-${index.toString().padLeft(3, '0')}',
    volume: _fixtureVolume,
  ),
  capturedAt: index >= 120
      ? null
      : DateTime.utc(2026, 6, 1).subtract(Duration(days: index ~/ 3)),
  width: 256,
  height: 256,
  bytes: index == 0 ? null : 1024 + index,
  isFavorite: index == 0 ? null : index.isEven,
);

List<MediaRef> _withPageOverlap(List<MediaRef> fixtures) => [
  ...fixtures.take(50),
  fixtures[49],
  ...fixtures.skip(50).take(49),
  fixtures[98],
  ...fixtures.skip(99),
];

final class _FixtureClock implements Clock {
  const _FixtureClock();
  @override
  DateTime now() => DateTime.utc(2026, 12, 10, 12);
}

/// Supplies metadata from memory only. No method delegates to a native source.
final class _SyntheticGallery implements GalleryRepository {
  _SyntheticGallery(
    this.source, {
    this.secondPageRequested,
    this.releaseSecondPage,
    this.rejectPagination = false,
  });

  List<MediaRef> source;
  final Completer<void>? secondPageRequested;
  final Completer<void>? releaseSecondPage;
  final bool rejectPagination;
  int pageCalls = 0;

  @override
  Future<Result<PermissionState>> permission() async =>
      const Success(PermissionState.authorized);

  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) async {
    pageCalls++;
    if (rejectPagination) {
      throw StateError('Persisted snapshot was enumerated again');
    }
    if (pageCalls == 2 && secondPageRequested != null) {
      secondPageRequested!.complete();
      await releaseSecondPage!.future;
    }
    final cursorIndex = cursor == null
        ? -1
        : source.indexWhere((media) => media.id == cursor);
    if (cursor != null && cursorIndex == -1) {
      return const Failed(Failure.invalidCursor);
    }
    final start = cursorIndex + 1;
    final pageSize = limit < 50 ? limit : 50;
    final end = start + pageSize < source.length
        ? start + pageSize
        : source.length;
    return Success(
      AssetPage(
        items: source.getRange(start, end),
        nextCursor: end < source.length ? source[end - 1].id : null,
      ),
    );
  }

  @override
  Future<Result<PermissionState>> requestPermission() =>
      throw UnsupportedError('Synthetic test never requests photo permission');

  @override
  Future<Result<List<GalleryAlbum>>> listAlbums() =>
      throw UnsupportedError('Synthetic test never reads device albums');

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) =>
      throw UnsupportedError('Synthetic snapshot never reads image contents');

  @override
  Future<Result<MediaRef?>> resolve(MediaId id) =>
      throw UnsupportedError('Synthetic snapshot never resolves device media');

  @override
  Stream<void> observeChanges() => const Stream.empty();
}
