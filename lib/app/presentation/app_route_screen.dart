import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/cleaning/domain/cleaning_session.dart';
import '../../features/cleaning/presentation/swipe_screen.dart';
import '../../features/cleaning/presentation/review_screen.dart';
import '../../features/cleaning/presentation/result_screen.dart';
import '../../features/cleaning/presentation/history_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/cleaning/application/swipe_controller.dart';
import '../../features/cleaning/presentation/widgets/trash_recovery_panel.dart';
import '../../features/home/application/home_overview.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/gallery/domain/permission_state.dart';
import '../../features/gallery/presentation/filter_screen.dart';
import '../../features/gallery/gallery_permission_providers.dart';
import '../../l10n/gallery_localizations.dart';
import '../../shared/widgets/gallery_components.dart';
import '../navigation/app_routes.dart';
import '../navigation/launch_controller.dart';
import '../navigation/navigation_actions.dart';
import '../theme.dart';

enum AppScreen {
  launch,
  welcome,
  permission,
  home,
  filter,
  session,
  review,
  result,
  history,
  settings,
  notFound,
  sessionUnavailable,
}

/// Navigation surface. Feature screens load persisted product state through
/// their controllers; startup/permission views never fabricate session data.
class AppRouteScreen extends ConsumerStatefulWidget {
  const AppRouteScreen({required this.screen, this.session, super.key});
  final AppScreen screen;
  final CleaningSession? session;
  @override
  ConsumerState<AppRouteScreen> createState() => _AppRouteScreenState();
}

class _AppRouteScreenState extends ConsumerState<AppRouteScreen> {
  bool _resuming = false;
  bool _openingFilter = false;

  Future<void> _resume(String id) async {
    if (_resuming) return;
    final hint = ref.read(homeSessionHintProvider);
    if (hint.id != id || hint.blocked) return;
    setState(() => _resuming = true);
    final revision = ref.read(galleryPermissionProvider).revision;
    final session = await ref
        .read(navigationActionsProvider.notifier)
        .resume(id);
    if (!mounted) return;
    setState(() => _resuming = false);
    final currentHint = ref.read(homeSessionHintProvider);
    if (currentHint.id != id ||
        currentHint.blocked ||
        currentHint.loading ||
        currentHint.failed ||
        session == null ||
        ref.read(galleryPermissionProvider).revision != revision ||
        !ref.read(galleryPermissionProvider).canRead ||
        GoRouter.of(context).state.uri.path != AppRoutes.home) {
      return;
    }
    context.go(sessionDestination(session));
  }

  Future<void> _openFilter() async {
    if (_openingFilter || _resuming) return;
    setState(() => _openingFilter = true);
    try {
      await context.push(AppRoutes.filter);
    } finally {
      if (mounted) setState(() => _openingFilter = false);
    }
  }

  Future<void> _resumeSaved(String id) async {
    if (_resuming || _openingFilter) return;
    final permission = ref.read(galleryPermissionProvider).revision;
    setState(() => _resuming = true);
    final session = await ref
        .read(navigationActionsProvider.notifier)
        .resume(id);
    if (!mounted) return;
    setState(() => _resuming = false);
    if (session != null &&
        session.id == id &&
        ref.read(galleryPermissionProvider).canRead &&
        ref.read(galleryPermissionProvider).revision == permission &&
        GoRouter.of(context).state.uri.path == AppRoutes.home) {
      context.go(sessionDestination(session));
    }
  }

  void _back() {
    if (widget.screen == AppScreen.review &&
        ref.read(swipeControllerProvider).busy) {
      return;
    }
    switch (widget.screen) {
      case AppScreen.session || AppScreen.result:
        context.go(AppRoutes.home);
      case AppScreen.review:
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.session(widget.session!.id));
        }
      default:
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.home);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reviewBusy =
        widget.screen == AppScreen.review &&
        ref.watch(swipeControllerProvider).busy;
    if (widget.screen == AppScreen.session) {
      return SwipeScreen(
        sessionId: widget.session!.id,
        onBack: _back,
        onReview: (session) {
          if (mounted &&
              ModalRoute.isCurrentOf(context) == true &&
              GoRouter.of(context).state.uri.path ==
                  AppRoutes.session(session.id)) {
            context.go(AppRoutes.review(session.id));
          }
        },
      );
    }
    if (widget.screen == AppScreen.result) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: ResultScreen(
          sessionId: widget.session!.id,
          onHome: () => context.go(AppRoutes.home),
          onHistory: () => context.push(AppRoutes.history),
        ),
      );
    }
    if (widget.screen == AppScreen.history) {
      return HistoryScreen(
        onBack: _back,
        onOpenResult: (id) => context.push(AppRoutes.result(id)),
      );
    }
    if (widget.screen == AppScreen.settings) {
      return SettingsScreen(
        onBack: _back,
        onPermission: () => context.push('${AppRoutes.permission}?manage=1'),
        onHistory: () => context.push(AppRoutes.history),
      );
    }
    if (widget.screen == AppScreen.review) {
      return ReviewScreen(
        sessionId: widget.session!.id,
        onBack: (session) => context.go(
          ref.read(swipeControllerProvider).trashInDoubt ||
                  {
                    CleaningSessionStatus.completed,
                    CleaningSessionStatus.partial,
                    CleaningSessionStatus.executing,
                    CleaningSessionStatus.recoveryRequired,
                  }.contains(session.status)
              ? AppRoutes.result(session.id)
              : session.cursor == null
              ? AppRoutes.home
              : AppRoutes.session(session.id),
        ),
        onUndone: () {
          if (mounted &&
              GoRouter.of(context).state.uri.path ==
                  AppRoutes.review(widget.session!.id)) {
            context.go(AppRoutes.session(widget.session!.id));
          }
        },
      );
    }
    if (widget.screen == AppScreen.home) {
      return HomeScreen(
        onStart: _openFilter,
        onHistory: () => context.push(AppRoutes.history),
        onSettings: () => context.push(AppRoutes.settings),
        onPermission: () => context.push('${AppRoutes.permission}?manage=1'),
        onResume: _resume,
        onReadOnly: (id) => context.go(AppRoutes.result(id)),
        onResumeSaved: _resumeSaved,
        busy: _resuming || _openingFilter,
      );
    }
    if (widget.screen == AppScreen.filter) {
      return FilterScreen(
        onBack: _back,
        onSessionStarted: (session) {
          if (mounted &&
              GoRouter.of(context).state.uri.path == AppRoutes.filter) {
            context.go(AppRoutes.session(session.id));
          }
        },
      );
    }
    final l10n = GalleryLocalizations.of(context);
    final access = ref.watch(galleryPermissionProvider);
    final launch = ref.watch(launchControllerProvider);
    final problem = ref.watch(navigationActionsProvider);
    final screen = widget.screen;
    final title = switch (screen) {
      AppScreen.welcome => l10n.welcomeTitle,
      AppScreen.permission => l10n.permissionTitle,
      AppScreen.home => l10n.homeTitle,
      AppScreen.filter => l10n.filterTitle,
      AppScreen.session => l10n.sessionTitle,
      AppScreen.review => l10n.reviewTitle,
      AppScreen.result => l10n.resultTitle,
      AppScreen.history => l10n.historyTitle,
      AppScreen.settings => l10n.settingsTitle,
      AppScreen.notFound => l10n.routeNotFoundTitle,
      AppScreen.sessionUnavailable => l10n.sessionUnavailableTitle,
      AppScreen.launch => l10n.appTitle,
    };
    Widget action(
      String label,
      VoidCallback? callback, {
      bool busy = false,
      bool secondary = false,
    }) => Padding(
      padding: EdgeInsets.only(top: GalleryLayout.gap),
      child: GalleryAction(
        label: label,
        onPressed: reviewBusy ? null : callback,
        busy: busy,
        kind: secondary
            ? GalleryActionKind.secondary
            : GalleryActionKind.primary,
      ),
    );
    Widget notice(
      String text, {
      GalleryNoticeKind kind = GalleryNoticeKind.info,
    }) => Padding(
      padding: EdgeInsets.only(top: GalleryLayout.gap),
      child: GalleryNotice(message: text, kind: kind),
    );
    final protected = [
      AppScreen.home,
      AppScreen.filter,
      AppScreen.session,
      AppScreen.review,
    ].contains(screen);
    final children = <Widget>[];
    if (protected && !access.canRead) {
      children.add(Text(l10n.permissionChecking));
    } else {
      switch (screen) {
        case AppScreen.launch:
          if (launch.hasError) {
            children.addAll([
              notice(l10n.startupError, kind: GalleryNoticeKind.error),
              action(
                l10n.commonRetry,
                ref.read(launchControllerProvider.notifier).retry,
              ),
            ]);
          } else {
            children.addAll([
              GalleryLoadingIndicator(label: l10n.startupLoading),
              Text(l10n.startupLoading),
            ]);
          }
        case AppScreen.welcome:
          children.addAll([
            Text(l10n.welcomeBody),
            Text(l10n.welcomeControls),
            Text(l10n.candidateHelp),
            Text(l10n.welcomePrivacy),
            notice(l10n.trashPolicy),
            Padding(
              padding: EdgeInsets.only(top: GalleryLayout.controlGap),
              child: Text(
                l10n.trashRetention,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            action(
              l10n.commonContinue,
              launch.isLoading
                  ? null
                  : ref.read(launchControllerProvider.notifier).completeWelcome,
            ),
          ]);
        case AppScreen.permission:
          final controller = ref.read(galleryPermissionProvider.notifier);
          final text = access.access?.supported == false
              ? l10n.permissionUnsupported
              : switch (access.permission) {
                  PermissionState.authorized => l10n.permissionFull,
                  PermissionState.limited => l10n.permissionLimited,
                  PermissionState.denied => l10n.permissionDenied,
                  PermissionState.restricted => l10n.permissionRestricted,
                  PermissionState.loading => l10n.permissionChecking,
                  PermissionState.unknown => l10n.permissionBody,
                };
          children.addAll([
            const TrashRecoveryPanel(),
            Text(text),
            if (access.permission == PermissionState.loading)
              Padding(
                padding: EdgeInsets.all(GalleryLayout.inset),
                child: GalleryLoadingIndicator(label: l10n.permissionChecking),
              ),
            if (access.problem != null)
              notice(l10n.permissionActionError, kind: GalleryNoticeKind.error),
            if (!access.canRead)
              action(
                l10n.permissionAction,
                access.canRequest ? controller.requestPermission : null,
                busy: access.actionInFlight,
              ),
            if (access.canManageSelectedPhotos)
              action(
                l10n.permissionSelection,
                controller.manageSelectedPhotos,
                secondary: true,
              ),
            if (access.canOpenSettings)
              action(
                l10n.permissionSettings,
                controller.openSettings,
                secondary: true,
              ),
            action(
              l10n.permissionRefresh,
              access.canRefresh ? controller.refresh : null,
              secondary: true,
            ),
            if (access.canRead)
              action(l10n.commonContinue, () => context.go(AppRoutes.home)),
          ]);
        case AppScreen.home ||
            AppScreen.filter ||
            AppScreen.session ||
            AppScreen.review ||
            AppScreen.result ||
            AppScreen.history ||
            AppScreen.settings:
          break;
        case AppScreen.notFound:
          children.addAll([
            Text(l10n.routeNotFoundBody),
            action(l10n.goHome, () => context.go(AppRoutes.home)),
          ]);
        case AppScreen.sessionUnavailable:
          children.addAll([
            Text(l10n.sessionUnavailableBody),
            action(l10n.goHome, () => context.go(AppRoutes.home)),
          ]);
      }
      if (problem != null) {
        children.add(
          notice(
            problem == NavigationProblem.pauseFailed
                ? l10n.navigationPauseFailed
                : l10n.navigationResumeFailed,
            kind: GalleryNoticeKind.error,
          ),
        );
      }
    }
    final canBack =
        ![
          AppScreen.launch,
          AppScreen.welcome,
          AppScreen.home,
        ].contains(screen) &&
        (screen != AppScreen.permission || context.canPop());
    final scaffold = Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: canBack
            ? IconButton(
                tooltip: l10n.commonBack,
                onPressed: reviewBusy ? null : _back,
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        title: Text(title),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(GalleryLayout.inset),
          children: children,
        ),
      ),
    );
    if ([
      AppScreen.session,
      AppScreen.review,
      AppScreen.result,
    ].contains(screen)) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: scaffold,
      );
    }
    return scaffold;
  }
}
