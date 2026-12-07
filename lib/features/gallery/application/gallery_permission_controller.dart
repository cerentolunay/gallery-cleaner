import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result.dart';
import '../domain/gallery_permission_gateway.dart';
import '../domain/permission_state.dart';

enum GalleryPermissionProblem { checkFailed, actionFailed }

final class GalleryPermissionViewState {
  const GalleryPermissionViewState({
    this.permission = PermissionState.unknown,
    this.access,
    this.problem,
    this.revision = 0,
    this.foreground = true,
    this.actionInFlight = false,
  });

  final PermissionState permission;
  final GalleryPermissionAccess? access;
  final GalleryPermissionProblem? problem;
  final int revision;
  final bool foreground;
  final bool actionInFlight;

  bool get canRead =>
      foreground &&
      !actionInFlight &&
      permission == access?.permission &&
      (access?.hasAccess ?? false);

  bool get canRefresh => foreground && !actionInFlight;

  bool get canRequest =>
      canRefresh &&
      (access?.supported ?? false) &&
      (permission == PermissionState.unknown ||
          permission == PermissionState.denied);

  bool get canOpenSettings =>
      canRefresh &&
      permission != PermissionState.loading &&
      (access?.canOpenSettings ?? false);

  bool get canManageSelectedPhotos =>
      canRefresh &&
      permission == PermissionState.limited &&
      (access?.canManageSelectedPhotos ?? false);
}

/// Application state and concurrency only. No platform API or media reads.
class GalleryPermissionController extends Notifier<GalleryPermissionViewState> {
  GalleryPermissionController({required this.gatewayProvider});

  final Provider<GalleryPermissionGateway> gatewayProvider;
  late GalleryPermissionGateway _gateway;
  int _revision = 0;
  bool _foreground = true;
  Object? _action;

  @override
  GalleryPermissionViewState build() {
    _gateway = ref.watch(gatewayProvider);
    _revision++;
    ref.onDispose(() => _revision++);
    return GalleryPermissionViewState(
      revision: _revision,
      foreground: _foreground,
      actionInFlight: _action != null,
    );
  }

  void suspend() {
    _foreground = false;
    _revision++;
    state = GalleryPermissionViewState(
      revision: _revision,
      foreground: false,
      actionInFlight: _action != null,
    );
  }

  Future<void> resume() {
    _foreground = true;
    return refresh();
  }

  Future<void> refresh() => _refresh();

  Future<void> _refresh({bool actionFailed = false}) async {
    if (!_foreground) return;
    final revision = ++_revision;
    state = GalleryPermissionViewState(
      permission: PermissionState.loading,
      revision: revision,
      actionInFlight: _action != null,
    );
    // A lifecycle resume during a system picker must not start a second
    // mutation or publish a possibly stale grant. The action rechecks on exit.
    if (_action != null) return;

    Result<GalleryPermissionAccess> result;
    try {
      result = await _gateway.check();
    } catch (_) {
      result = const Failed(Failure.galleryUnavailable);
    }
    if (!ref.mounted || !_foreground || revision != _revision) return;

    if (result case Success<GalleryPermissionAccess>(
      :final value,
    ) when value.permission != PermissionState.loading) {
      state = GalleryPermissionViewState(
        permission: value.permission,
        access: value,
        revision: revision,
        problem: actionFailed ? GalleryPermissionProblem.actionFailed : null,
      );
    } else {
      state = GalleryPermissionViewState(
        revision: revision,
        problem: GalleryPermissionProblem.checkFailed,
      );
    }
  }

  Future<void> requestPermission() async {
    if (!state.canRequest) return;
    await _runAction(_gateway.request);
  }

  Future<void> openSettings() async {
    if (!state.canOpenSettings) return;
    await _runAction(_gateway.openSettings);
  }

  Future<void> manageSelectedPhotos() async {
    if (!state.canManageSelectedPhotos) return;
    await _runAction(_gateway.manageSelectedPhotos);
  }

  Future<void> _runAction<T>(Future<Result<T>> Function() action) async {
    if (!_foreground || _action != null) return;
    final token = Object();
    _action = token;
    state = GalleryPermissionViewState(
      permission: PermissionState.loading,
      revision: ++_revision,
      actionInFlight: true,
    );
    var failed = false;
    try {
      failed = await action() is Failed<T>;
    } catch (_) {
      failed = true;
    }
    if (!ref.mounted || !identical(_action, token)) return;
    _action = null;
    // Never trust an earlier action result or open the permission dialog
    // automatically. Only a fresh read can restore the access gate.
    if (_foreground) {
      await _refresh(actionFailed: failed);
    } else {
      state = GalleryPermissionViewState(
        revision: _revision,
        foreground: false,
        problem: failed ? GalleryPermissionProblem.actionFailed : null,
      );
    }
  }
}
