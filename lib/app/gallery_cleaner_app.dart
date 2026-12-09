import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gallery_localizations.dart';
import 'presentation/app_permission_lifecycle.dart';
import 'router.dart';
import 'theme.dart';

class GalleryCleanerApp extends ConsumerWidget {
  const GalleryCleanerApp({
    this.locale,
    this.themeMode = ThemeMode.system,
    super.key,
  });
  final Locale? locale;
  final ThemeMode themeMode;
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    onGenerateTitle: (context) => GalleryLocalizations.of(context).appTitle,
    debugShowCheckedModeBanner: false,
    theme: GalleryTheme.light,
    darkTheme: GalleryTheme.dark,
    themeMode: themeMode,
    locale: locale,
    localizationsDelegates: GalleryLocalizations.localizationsDelegates,
    supportedLocales: GalleryLocalizations.supportedLocales,
    routerConfig: ref.watch(appRouterProvider),
    builder: (_, child) => AppPermissionLifecycle(child: child!),
  );
}
