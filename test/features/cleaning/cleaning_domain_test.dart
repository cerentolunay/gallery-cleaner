import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/domain/cleaning_session.dart';
import 'package:gallery_cleaner/features/cleaning/domain/swipe_decision.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/gallery/domain/gallery_filter.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';

void main() {
  test('a new domain session may have no current item', () {
    final time = DateTime.parse('2026-01-01T03:00:00+03:00');
    final session = CleaningSession(
      id: 'test-session',
      filter: GalleryFilter(),
      status: CleaningSessionStatus.active,
      revision: 0,
      createdAt: time,
      updatedAt: time,
    );

    expect(session.status, CleaningSessionStatus.active);
    expect(session.cursor, isNull);
    expect(session.revision, 0);
    expect(session.createdAt.isUtc, isTrue);
    expect(session.updatedAt, session.createdAt);
  });

  test('candidate decisions remain separate from per-item trash outcomes', () {
    const id = MediaId(platform: MediaPlatform.ios, nativeId: 'fixture-01');
    const other = MediaId(platform: MediaPlatform.ios, nativeId: 'fixture-02');
    final input = {
      id: const TrashItemOutcome(TrashItemStatus.unknown),
      other: const TrashItemOutcome(TrashItemStatus.cancelled),
    };
    final result = TrashResult(operationId: 'test-operation', items: input);

    input[id] = const TrashItemOutcome(TrashItemStatus.success);

    expect(SwipeDecision.values, [SwipeDecision.keep, SwipeDecision.candidate]);
    expect(result.items[id]?.status, TrashItemStatus.unknown);
    expect(result.items[other]?.status, TrashItemStatus.cancelled);
    expect(() => result.items.clear(), throwsUnsupportedError);
  });
}
