import 'package:flutter_test/flutter_test.dart';
import 'package:gallery_cleaner/features/cleaning/data/unsupported_trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_gateway.dart';
import 'package:gallery_cleaner/features/cleaning/domain/trash_result.dart';
import 'package:gallery_cleaner/features/gallery/domain/media_id.dart';

void main() {
  const gateway = UnsupportedTrashGateway();
  const first = MediaId(
    platform: MediaPlatform.ios,
    nativeId: 'synthetic-local/L0/001',
  );
  const second = MediaId(
    platform: MediaPlatform.ios,
    nativeId: 'synthetic-local/L0/002',
  );

  test('unverified platform always reports unsupported', () async {
    expect(await gateway.capabilities(), TrashCapability.unsupported);
  });
  test(
    'request rejects every pinned opaque iOS ref without native IO',
    () async {
      final value = await gateway.requestTrash(
        operationId: 'fixture-operation',
        assetIds: [first, second],
      );
      expect(value.operationId, 'fixture-operation');
      expect(value.items.keys, unorderedEquals([first, second]));
      expect(
        value.items.values.every(
          (item) =>
              item.status == TrashItemStatus.failed &&
              item.errorCode == TrashErrorCode.unsupported,
        ),
        isTrue,
      );
    },
  );
  test(
    'reconcile preserves uncertainty instead of asserting failure or cancellation',
    () async {
      final value = await gateway.reconcile(
        operationId: 'existing-operation',
        assetIds: [first, second],
      );
      expect(value.operationId, 'existing-operation');
      expect(
        value.items.values.every(
          (item) =>
              item.status == TrashItemStatus.unknown &&
              item.errorCode == TrashErrorCode.unsupported,
        ),
        isTrue,
      );
    },
  );
  test('caller mutation cannot change immutable item results', () async {
    final input = [first, second];
    final pending = gateway.requestTrash(
      operationId: 'fixture-operation',
      assetIds: input,
    );
    input.clear();
    final value = await pending;
    expect(value.items.length, 2);
    expect(() => value.items.clear(), throwsUnsupportedError);
  });
  test(
    'repeated request and reconcile never invent successful items',
    () async {
      for (var i = 0; i < 3; i++) {
        final request = await gateway.requestTrash(
          operationId: 'existing-operation',
          assetIds: [first],
        );
        final reconcile = await gateway.reconcile(
          operationId: 'existing-operation',
          assetIds: [first],
        );
        expect(request.items[first]!.status, TrashItemStatus.failed);
        expect(reconcile.items[first]!.status, TrashItemStatus.unknown);
      }
    },
  );
}
