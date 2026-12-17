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
import '../../features/home/application/home_overview.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/gallery/presentation/filter_screen.dart';
import '../../features/gallery/gallery_permission_providers.dart';
import '../../l10n/gallery_localizations.dart';
import '../../shared/widgets/gallery_components.dart';
import '../navigation/app_routes.dart';
import '../navigation/launch_controller.dart';
import '../navigation/navigation_actions.dart';
import '../theme.dart';
import '../../shared/widgets/gallery_brand.dart';
import 'onboarding_screen.dart';
import 'permission_screen.dart';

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
  const AppRouteScreen({
    required this.screen,
    this.session,
    this.filterInitialTab = PhotoSelectionTab.all,
    super.key,
  });
  final AppScreen screen;
  final CleaningSession? session;
  final PhotoSelectionTab filterInitialTab;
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

  Future<void> _openFilter([
    PhotoSelectionTab tab = PhotoSelectionTab.all,
  ]) async {
    if (_openingFilter || _resuming) return;
    setState(() => _openingFilter = true);
    try {
      await context.push(
        tab == PhotoSelectionTab.all
            ? AppRoutes.filter
            : '${AppRoutes.filter}?tab=${tab.name}',
      );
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
          onHistory: () => context.go(AppRoutes.history),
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
        onHistory: () => context.go(AppRoutes.history),
      );
    }
    if (widget.screen == AppScreen.review) {
      return ReviewScreen(
        sessionId: widget.session!.id,
        onExit: () => context.go(AppRoutes.home),
        onCleared: () {
          if (mounted &&
              GoRouter.of(context).state.uri.path ==
                  AppRoutes.review(widget.session!.id)) {
            context.go(AppRoutes.home);
          }
        },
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
      );
    }
    if (widget.screen == AppScreen.home) {
      return HomeScreen(
        hasBottomNavigation: true,
        onAlbums: () => _openFilter(PhotoSelectionTab.album),
        onDate: () => _openFilter(PhotoSelectionTab.date),
        onStart: _openFilter,
        onHistory: () => context.go(AppRoutes.history),
        onSettings: () => context.go(AppRoutes.settings),
        onPermission: () => context.push('${AppRoutes.permission}?manage=1'),
        onResume: _resume,
        onReadOnly: (id) => context.go(AppRoutes.result(id)),
        onResumeSaved: _resumeSaved,
        busy: _resuming || _openingFilter,
      );
    }
    if (widget.screen == AppScreen.filter) {
      return FilterScreen(
        initialTab: widget.filterInitialTab,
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
    final launch = ref.watch(launchControllerProvider);
    if (widget.screen == AppScreen.launch) {
      if (!launch.hasError) return const GallerySplashView();
      return Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(GalleryLayout.inset),
            child: GalleryStateView(
              title: l10n.startupError,
              icon: Icons.error_outline,
              actionLabel: l10n.commonRetry,
              onAction: ref.read(launchControllerProvider.notifier).retry,
            ),
          ),
        ),
      );
    }
    if (widget.screen == AppScreen.welcome) {
      return GalleryOnboardingScreen(
        busy: launch.isLoading,
        onComplete: launch.isLoading
            ? null
            : ref.read(launchControllerProvider.notifier).completeWelcome,
      );
    }
    if (widget.screen == AppScreen.permission) {
      return GalleryPermissionScreen(
        onContinue: () => context.go(AppRoutes.home),
        // Deferring permission opens preferences; protected photo routes still
        // require access and no platform permission is granted implicitly.
        onNotNow: () => context.go(AppRoutes.settings),
        onBack: context.canPop() ? _back : null,
      );
    }
    final missingSession = widget.screen == AppScreen.sessionUnavailable;
    final title = missingSession
        ? l10n.sessionUnavailableTitle
        : l10n.routeNotFoundTitle;
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(GalleryLayout.inset),
          child: GalleryStateView(
            title: title,
            icon: missingSession
                ? Icons.photo_library_outlined
                : Icons.explore_off_outlined,
            message: missingSession
                ? l10n.sessionUnavailableBody
                : l10n.routeNotFoundBody,
            actionLabel: l10n.goHome,
            onAction: () => context.go(AppRoutes.home),
          ),
        ),
      ),
    );
  }
}
