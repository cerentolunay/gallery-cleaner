import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/result.dart';
import '../features/cleaning/domain/cleaning_session.dart';
import '../features/gallery/gallery_permission_providers.dart';
import 'navigation/app_routes.dart';
import 'navigation/launch_controller.dart';
import 'navigation/navigation_actions.dart';
import 'presentation/app_route_screen.dart';
import 'theme.dart';
import 'presentation/tab_shell.dart';
import '../features/gallery/presentation/filter_screen.dart';

final initialAppLocationProvider = Provider<String>((ref) => AppRoutes.home);

/// Router survives permission refreshes; async admission only reads session
/// metadata. No redirect starts/resumes a session or submits native operations.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  var epoch = 0;
  var startupRouted = false;
  String? startupIntent;
  String latestLocation = AppRoutes.launch;
  final admitted = <String, CleaningSession>{};
  void changed() {
    epoch++;
    refresh.value++;
  }

  ref.listen(launchControllerProvider, (_, _) => changed());
  ref.listen(galleryPermissionProvider, (_, _) => changed());
  ref.listen(navigationBlockingSessionProvider, (_, _) => changed());
  ref.listen(navigationCleaningRepositoryProvider, (_, _) => changed());
  late final GoRouter router;

  Page<void> page(BuildContext context, GoRouterState state, Widget child) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return NoTransitionPage(key: state.pageKey, child: child);
    }
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: GalleryMotion.duration(context, 'overlayMs'),
      reverseTransitionDuration: GalleryMotion.duration(context, 'overlayMs'),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  GoRoute route(String path, AppScreen screen) => GoRoute(
    path: path,
    pageBuilder: (context, state) =>
        page(context, state, AppRouteScreen(screen: screen)),
  );

  // Keep global startup/permission redirects synchronous. Session metadata IO
  // belongs to route-level admission, so stale startup redirect chains cannot
  // race a later valid session request.
  Future<String?> admit(BuildContext context, GoRouterState route) async {
    final generation = epoch;
    final permission = ref.read(galleryPermissionProvider);
    final parts = route.uri.pathSegments;
    final isResult = parts.length == 3 && parts.last == 'result';
    final id = route.pathParameters['id'];
    if (id == null || id.isEmpty) return AppRoutes.sessionUnavailable;
    final repository = ref.read(navigationCleaningRepositoryProvider);
    CleaningSession? session;
    try {
      final result = await repository?.load(id);
      if (result is Success<CleaningSession?> && result.value?.id == id) {
        session = result.value;
      }
    } catch (_) {
      // Unknown/missing IDs and private native/DB errors share a safe view.
    }
    if (!ref.mounted) return AppRoutes.launch;
    if (generation != epoch && latestLocation != route.uri.toString()) {
      return latestLocation;
    }
    if (!isResult &&
        ref.read(galleryPermissionProvider).revision != permission.revision) {
      return AppRoutes.permission;
    }
    if (session == null) return AppRoutes.sessionUnavailable;
    // Keep the previous admitted session until its asynchronous onExit
    // pause has completed, including direct session-to-session navigation.
    admitted.remove(id);
    admitted[id] = session;
    if (admitted.length > 2) {
      final currentId = router.routerDelegate.currentConfiguration.isEmpty
          ? null
          : router.state.pathParameters['id'];
      final stale = admitted.keys.firstWhere(
        (key) => key != id && key != currentId,
      );
      admitted.remove(stale);
    }
    final resultStatus = switch (session.status) {
      CleaningSessionStatus.executing ||
      CleaningSessionStatus.completed ||
      CleaningSessionStatus.partial ||
      CleaningSessionStatus.recoveryRequired => true,
      _ => false,
    };
    if (resultStatus) return isResult ? null : AppRoutes.result(id);
    if (isResult) return sessionDestination(session);
    if (parts.length == 2 && session.status == CleaningSessionStatus.review) {
      return AppRoutes.review(id);
    }
    if (parts.last == 'review' &&
        session.status != CleaningSessionStatus.review) {
      return AppRoutes.session(id);
    }
    return null;
  }

  router = GoRouter(
    initialLocation: ref.watch(initialAppLocationProvider),
    refreshListenable: refresh,
    debugLogDiagnostics: false,
    redirect: (context, route) {
      epoch++;
      latestLocation = route.uri.toString();
      final launch = ref.read(launchControllerProvider);
      final path = route.uri.path;
      if (launch.isLoading || launch.hasError) {
        if (!startupRouted && path != AppRoutes.launch) {
          startupIntent ??= route.uri.toString();
        }
        return path == AppRoutes.launch ? null : AppRoutes.launch;
      }
      final snapshot = launch.requireValue;
      if (!snapshot.welcomeCompleted && snapshot.unresolvedSessionId == null) {
        startupIntent = null;
        return path == AppRoutes.welcome ? null : AppRoutes.welcome;
      }
      final permission = ref.read(galleryPermissionProvider);
      final blocking = ref.read(navigationBlockingSessionProvider);
      final pendingId = blocksEditing(blocking)
          ? blocking!.id
          : snapshot.unresolvedSessionId;
      if (!startupRouted) {
        if (pendingId != null) {
          startupRouted = true;
          startupIntent = null;
          if (path != AppRoutes.result(pendingId)) {
            return AppRoutes.result(pendingId);
          }
        } else {
          final checking =
              permission.access == null && permission.problem == null;
          if (checking) {
            return path == AppRoutes.launch ? null : AppRoutes.launch;
          }
          startupRouted = true;
          final destination = startupIntent;
          startupIntent = null;
          if (permission.canRead &&
              destination != null &&
              destination != route.uri.toString() &&
              ![
                AppRoutes.launch,
                AppRoutes.welcome,
                AppRoutes.permission,
                AppRoutes.home,
              ].contains(Uri.parse(destination).path)) {
            return destination;
          }
        }
      }
      final isEntry = [AppRoutes.launch, AppRoutes.welcome].contains(path);
      if (pendingId != null && isEntry) return AppRoutes.result(pendingId);
      if (isEntry ||
          (path == AppRoutes.permission &&
              route.uri.queryParameters['manage'] != '1')) {
        final target = permission.canRead
            ? AppRoutes.home
            : AppRoutes.permission;
        return path == target ? null : target;
      }
      final parts = route.uri.pathSegments;
      final isSession = parts.length >= 2 && parts.first == 'session';
      final isResult = isSession && parts.length == 3 && parts.last == 'result';
      final isProtected =
          path == AppRoutes.home ||
          path == AppRoutes.filter ||
          (isSession && !isResult);
      if (pendingId != null &&
          (path == AppRoutes.filter || (isSession && !isResult))) {
        return AppRoutes.result(pendingId);
      }
      if (isProtected && !permission.canRead) return AppRoutes.permission;

      return null;
    },
    errorPageBuilder: (context, state) =>
        page(context, state, const AppRouteScreen(screen: AppScreen.notFound)),
    routes: [
      route(AppRoutes.launch, AppScreen.launch),
      route(AppRoutes.welcome, AppScreen.welcome),
      route(AppRoutes.permission, AppScreen.permission),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            GalleryTabShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [route(AppRoutes.home, AppScreen.home)]),
          StatefulShellBranch(
            routes: [route(AppRoutes.history, AppScreen.history)],
          ),
          StatefulShellBranch(
            routes: [route(AppRoutes.settings, AppScreen.settings)],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.filter,
        pageBuilder: (context, state) => page(
          context,
          state,
          AppRouteScreen(
            screen: AppScreen.filter,
            filterInitialTab: switch (state.uri.queryParameters['tab']) {
              'album' => PhotoSelectionTab.album,
              'date' => PhotoSelectionTab.date,
              _ => PhotoSelectionTab.all,
            },
          ),
        ),
      ),
      route(AppRoutes.sessionUnavailable, AppScreen.sessionUnavailable),
      GoRoute(
        path: '/session/:id',
        redirect: admit,
        onExit: (_, state) async {
          final session = admitted[state.pathParameters['id']];
          if (session == null ||
              !ref.read(galleryPermissionProvider).canRead ||
              blocksEditing(ref.read(navigationBlockingSessionProvider))) {
            return true;
          }
          if ([
            CleaningSessionStatus.active,
            CleaningSessionStatus.paused,
          ].contains(session.status)) {
            final destination = latestLocation;
            final paused = await ref
                .read(navigationActionsProvider.notifier)
                .pause(session.id);
            return ref.mounted && destination == latestLocation && paused;
          }
          return true;
        },
        pageBuilder: (context, state) => page(
          context,
          state,
          AppRouteScreen(
            screen: AppScreen.session,
            session: admitted[state.pathParameters['id']],
          ),
        ),
        routes: [
          GoRoute(
            path: 'review',
            pageBuilder: (context, state) => page(
              context,
              state,
              AppRouteScreen(
                screen: AppScreen.review,
                session: admitted[state.pathParameters['id']],
              ),
            ),
          ),
          GoRoute(
            path: 'result',
            pageBuilder: (context, state) => page(
              context,
              state,
              AppRouteScreen(
                screen: AppScreen.result,
                session: admitted[state.pathParameters['id']],
              ),
            ),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
