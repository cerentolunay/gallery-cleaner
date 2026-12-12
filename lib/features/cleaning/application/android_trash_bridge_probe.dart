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
  bool _requestInFlight = false;
  int get count => _ids.length;

  Future<String> permission() async {
    final value = await permissions.request();
    return value is Success ? 'Permission checked.' : 'Permission unavailable.';
  }

  Future<void> load({bool prepare = false}) async {
    if (_requestInFlight) throw StateError('Fixture request in progress');
    // A failed catalog read must never leave a stale submission enabled.
    _ids = const [];
    final catalog = await fixtures.load(prepare: prepare);
    if (catalog == null) return;
    _ids = catalog.ids;
    _operation = catalog.operationId;
    completed = false;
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
    if (_ids.length != 100 || unresolved || completed || _requestInFlight) {
      return 'Request blocked.';
    }
    _requestInFlight = true;
    // Close the gate before the first await, including fixture validation.
    unresolved = true;
    try {
      final checked = await fixtures.validate();
      if (checked.ids.length != _ids.length ||
          checked.operationId != _operation ||
          List.generate(
            _ids.length,
            (i) => checked.ids[i] != _ids[i],
          ).any((changed) => changed)) {
        throw StateError('Fixture catalog changed');
      }
      final op = 'eng19-${DateTime.now().microsecondsSinceEpoch}';
      _operation = op;
      await fixtures.saveOperation(op);
      if (recreate) await fixtures.armRecreation(op);
      final first = gateway.requestTrash(operationId: op, assetIds: _ids);
      // Intentional second request tests the native busy gate; it must not launch.
      final second = gateway.requestTrash(
        operationId: '$op-busy',
        assetIds: _ids,
      );
      final busy = await second;
      final value = await first;
      final busyOk = busy.items.values.every(
        (item) => item.errorCode == TrashErrorCode.busy,
      );
      return '${summary(value)}\nConcurrent request: ${busyOk ? 'busy' : 'unexpected result'}';
    } finally {
      _requestInFlight = false;
    }
  }

  Future<String> reconcile() async {
    if (_requestInFlight || _ids.length != 100) {
      return 'Load the existing catalog before reconciliation.';
    }
    if (_operation == null) {
      return 'No operation submitted.';
    }
    return summary(
      await gateway.reconcile(operationId: _operation!, assetIds: _ids),
    );
  }
}
