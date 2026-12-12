import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:gallery_cleaner/core/clock.dart';
import 'package:gallery_cleaner/core/result.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/data/drift_session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/decision_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/session_repository.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/gallery/domain/asset_page.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_ref.dart';
import 'package:gallery_cleaner/infrastructure/database/app_database.dart';
import 'package:gallery_cleaner/infrastructure/database/snapshot_staging_database.dart';

import '../../gallery/support/controlled_gallery_repository.dart';
import 'session_test_gallery.dart';

class DecisionGallery extends ControlledGalleryRepository {
  bool? favorite = false;
  bool missing = false;
  int resolves = 0;
  Uint8List? preview;
  Future<Result<MediaRef?>> Function(MediaId)? onResolve;
  @override
  Future<Result<MediaRef?>> resolve(MediaId id) async {
    resolves++;
    if (onResolve != null) return onResolve!(id);
    return Success(
      missing
          ? null
          : MediaRef(id: id, width: 16, height: 24, isFavorite: favorite),
    );
  }

  @override
  Future<Result<AssetPage>> pageAssets({
    required GalleryFilter filter,
    MediaId? cursor,
    required int limit,
  }) async {
    pageCalls++;
    return Success(AssetPage(items: List.generate(3, sessionFixturePhoto)));
  }

  @override
  Future<Result<Uint8List?>> thumbnail(MediaId id, {required int size}) async {
    thumbnailCalls++;
    return Success(preview);
  }
}

class DecisionFixture {
  DecisionFixture({QueryExecutor? executor})
    : db = AppDatabase(executor ?? NativeDatabase.memory()),
      staging = SnapshotStagingDatabase(NativeDatabase.memory());
  final AppDatabase db;
  final SnapshotStagingDatabase staging;
  final gallery = DecisionGallery();
  bool _closed = false;
  final clock = DecisionClock();
  late final sessions = DriftSessionRepository(
    database: db,
    staging: staging,
    gallery: gallery,
    clock: clock,
    newId: () => 'decision-fixture-session',
  );
  late final repository = DriftDecisionRepository(
    database: db,
    gallery: gallery,
    clock: clock,
  );

  Future<SessionPosition> start() async {
    final result = await sessions.start(GalleryFilter());
    if (result is! Success) throw StateError('Fixture snapshot failed');
    return position();
  }

  Future<SessionPosition> position() async =>
      (await sessions.position('decision-fixture-session')
              as Success<SessionPosition?>)
          .value!;
  DecisionCommand command(
    SessionPosition position, {
    int nonce = 1,
    SwipeDecision decision = SwipeDecision.keep,
  }) => DecisionCommand(
    sessionId: position.session.id,
    mediaId: position.current!.id,
    eventId:
        'd1:${position.session.revision}:${nonce.toRadixString(16).padLeft(32, '0')}',
    revision: position.session.revision,
    decision: decision,
  );
  Future<int> count(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM $table').getSingle())
          .read<int>('n');
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await staging.close();
    await db.close();
    await gallery.changes.close();
  }
}

class DecisionClock implements Clock {
  @override
  DateTime now() => DateTime.utc(2026, 12, 11, 12);
}
