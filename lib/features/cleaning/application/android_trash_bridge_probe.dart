import '../../../core/result.dart';
import '../../gallery/domain/gallery_permission_gateway.dart';
import '../../gallery/domain/media_id.dart';
import '../domain/trash_fixture_port.dart';
import '../domain/trash_gateway.dart';
import '../domain/trash_result.dart';

/// Debug fixture harness, separate from product execution orchestration.
final class AndroidTrashBridgeProbe {
  AndroidTrashBridgeProbe({
    required this.gateway,
    required this.fixtures,
    required this.permissions,
  });
  final TrashGateway gateway;
  final TrashFixturePort fixtures;
  final GalleryPermissionGateway permissions;
  List<MediaId> _ids = const [];
  String? _operation;
  bool unresolved = false;
  bool completed = false;
  int get count => _ids.length;

  Future<String> permission() async {
    final value = await permissions.request();
    return value is Success ? 'Permission checked.' : 'Permission unavailable.';
  }

  Future<void> load({bool prepare = false}) async {
    final catalog = await fixtures.load(prepare: prepare);
    if (catalog == null) return;
    _ids = catalog.ids;
    _operation = catalog.operationId;
    unresolved = _operation != null;
  }

  String summary(TrashResult value) {
    unresolved = value.items.values.any(
      (item) => item.status == TrashItemStatus.unknown,
    );
    completed = value.items.values.every(
      (item) => item.status == TrashItemStatus.success,
    );
    return [
      for (final status in TrashItemStatus.values)
        '${status.name}: ${value.items.values.where((item) => item.status == status).length}',
    ].join(', ');
  }

  Future<String> request({bool recreate = false}) async {
    if (_ids.length != 100 || unresolved || completed) {
      return 'Request blocked.';
    }
    final op = 'eng19-${DateTime.now().microsecondsSinceEpoch}';
    _operation = op;
    await fixtures.saveOperation(op);
    unresolved = true;
    final first = gateway.requestTrash(operationId: op, assetIds: _ids);
    // Intentional second request tests the native busy gate; it must not launch.
    final second = gateway.requestTrash(
      operationId: '$op-busy',
      assetIds: _ids,
    );
    final busy = await second;
    if (recreate) {
      // Explicit test mode: destroy/recreate the hosting Activity during the prompt.
      await fixtures.recreate();
    }
    final value = await first;
    final busyOk = busy.items.values.every(
      (item) => item.errorCode == TrashErrorCode.busy,
    );
    return '${summary(value)}\nConcurrent request: ${busyOk ? 'busy' : 'unexpected result'}';
  }

  Future<String> reconcile() async {
    if (_operation == null) {
      return 'No operation submitted.';
    }
    return summary(
      await gateway.reconcile(operationId: _operation!, assetIds: _ids),
    );
  }
}
