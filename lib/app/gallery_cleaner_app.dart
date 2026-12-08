import 'package:flutter/material.dart';

import '../features/gallery/presentation/gallery_preview_screen.dart';
import '../l10n/gallery_localizations.dart';
import 'theme.dart';

class GalleryCleanerApp extends StatelessWidget {
  const GalleryCleanerApp({
    this.locale,
    this.themeMode = ThemeMode.system,
    super.key,
  });
  final Locale? locale;
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => GalleryLocalizations.of(context).appTitle,
    debugShowCheckedModeBanner: false,
    theme: GalleryTheme.light,
    darkTheme: GalleryTheme.dark,
    themeMode: themeMode,
    locale: locale,
    localizationsDelegates: GalleryLocalizations.localizationsDelegates,
    supportedLocales: GalleryLocalizations.supportedLocales,
    home: const GalleryPreviewScreen(),
  );
}
