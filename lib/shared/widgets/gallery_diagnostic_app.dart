import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../l10n/gallery_localizations.dart';
import 'gallery_brand.dart';

/// Shared presentation for opt-in engineering probes; owns no platform work.
class GalleryDiagnosticApp extends StatelessWidget {
  const GalleryDiagnosticApp({required this.home, super.key});
  final Widget home;

  @override
  Widget build(BuildContext context) {
    GalleryBrandAssets.registerLicenses();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: GalleryTheme.light,
      darkTheme: GalleryTheme.dark,
      localizationsDelegates: GalleryLocalizations.localizationsDelegates,
      supportedLocales: GalleryLocalizations.supportedLocales,
      home: home,
    );
  }
}
