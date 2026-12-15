import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/domain/app_preferences.dart';
import '../features/settings/preferences_providers.dart';
import '../l10n/gallery_localizations.dart';
import '../shared/widgets/gallery_brand.dart';
import 'presentation/app_permission_lifecycle.dart';
import 'presentation/app_trash_recovery.dart';
import 'router.dart';
import 'theme.dart';

class GalleryCleanerApp extends ConsumerWidget {
  const GalleryCleanerApp({this.locale, this.themeMode, super.key});
  final Locale? locale;

  /// Null follows the last committed preference. Explicit values let component
  /// previews and isolated tests choose an appearance without saving it.
  final ThemeMode? themeMode;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    GalleryBrandAssets.registerLicenses();
    final preferences = ref.watch(preferencesControllerProvider).value;
    final savedTheme = switch (preferences?.theme ?? AppTheme.system) {
      AppTheme.system => ThemeMode.system,
      AppTheme.light => ThemeMode.light,
      AppTheme.dark => ThemeMode.dark,
    };
    final language = preferences?.language.code;
    return MaterialApp.router(
      onGenerateTitle: (context) => GalleryLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: GalleryTheme.light,
      darkTheme: GalleryTheme.dark,
      themeMode: themeMode ?? savedTheme,
      locale: locale ?? (language == null ? null : Locale(language)),
      localizationsDelegates: GalleryLocalizations.localizationsDelegates,
      supportedLocales: GalleryLocalizations.supportedLocales,
      routerConfig: ref.watch(appRouterProvider),
      builder: (_, child) =>
          AppPermissionLifecycle(child: AppTrashRecovery(child: child!)),
    );
  }
}
