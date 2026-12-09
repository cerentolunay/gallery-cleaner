import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../l10n/gallery_localizations.dart';
import 'gallery_components.dart';

/// Development-only component examples; no repository or native API access.
class DesignSystemPreviewApp extends StatefulWidget {
  const DesignSystemPreviewApp({super.key});
  @override
  State<DesignSystemPreviewApp> createState() => _DesignSystemPreviewAppState();
}

class _DesignSystemPreviewAppState extends State<DesignSystemPreviewApp> {
  Locale _locale = const Locale('tr');
  ThemeMode _mode = ThemeMode.system;
  bool _largeText = false;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: GalleryTheme.light,
    darkTheme: GalleryTheme.dark,
    themeMode: _mode,
    themeAnimationDuration: Duration.zero,
    locale: _locale,
    localizationsDelegates: GalleryLocalizations.localizationsDelegates,
    supportedLocales: GalleryLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: _largeText
            ? const TextScaler.linear(2)
            : MediaQuery.textScalerOf(context),
      ),
      child: child!,
    ),
    home: Builder(
      builder: (context) {
        final l10n = GalleryLocalizations.of(context);
        final gap = SizedBox(height: GalleryLayout.gap);
        return Scaffold(
          appBar: AppBar(title: Text(l10n.appTitle)),
          body: SafeArea(
            child: ListView(
              padding: EdgeInsets.all(GalleryLayout.inset),
              children: [
                Text(
                  l10n.previewTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                gap,
                Text(l10n.previewBody),
                gap,
                DropdownButtonFormField<Locale>(
                  initialValue: _locale,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.settingsLanguage),
                  items: const [
                    DropdownMenuItem(
                      value: Locale('tr'),
                      child: Text('Türkçe'),
                    ),
                    DropdownMenuItem(
                      value: Locale('en'),
                      child: Text('English'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _locale = value);
                  },
                ),
                gap,
                DropdownButtonFormField<ThemeMode>(
                  initialValue: _mode,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.settingsTheme),
                  items: [
                    DropdownMenuItem(
                      value: ThemeMode.system,
                      child: Text(l10n.themeSystem),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.light,
                      child: Text(l10n.themeLight),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.dark,
                      child: Text(l10n.themeDark),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _mode = value);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.previewLargeText),
                  value: _largeText,
                  onChanged: (value) => setState(() => _largeText = value),
                ),
                GalleryAction(
                  label: l10n.commonContinue,
                  onPressed: () => showDialog<void>(
                    context: context,
                    animationStyle: MediaQuery.disableAnimationsOf(context)
                        ? AnimationStyle.noAnimation
                        : AnimationStyle(
                            duration: GalleryMotion.duration(
                              context,
                              'overlayMs',
                            ),
                          ),
                    builder: (dialogContext) => GalleryConfirmation(
                      title: l10n.previewConfirmTitle,
                      message: l10n.previewConfirmBody,
                      confirmLabel: l10n.commonContinue,
                      onConfirm: () => Navigator.pop(dialogContext),
                      onCancel: () => Navigator.pop(dialogContext),
                    ),
                  ),
                ),
                gap,
                GalleryAction(
                  label: l10n.swpAction1,
                  onPressed: () {},
                  kind: GalleryActionKind.keep,
                ),
                gap,
                GalleryAction(
                  label: l10n.swpAction2,
                  onPressed: () {},
                  kind: GalleryActionKind.candidate,
                ),
                gap,
                GalleryAction(
                  label: l10n.swpAction3,
                  onPressed: () {},
                  kind: GalleryActionKind.secondary,
                ),
                gap,
                GalleryAction(
                  label: l10n.commonContinue,
                  onPressed: null,
                  disabledReason: l10n.previewDisabledReason,
                ),
                gap,
                GalleryAction(
                  label: l10n.commonWorking,
                  onPressed: () {},
                  busy: true,
                ),
                gap,
                GalleryNotice(message: l10n.candidateHelp),
                gap,
                GalleryNotice(
                  message: l10n.favoriteExplanation,
                  kind: GalleryNoticeKind.protected,
                ),
                gap,
                GalleryNotice(
                  message: l10n.permissionLimited,
                  kind: GalleryNoticeKind.warning,
                ),
                gap,
                GalleryNotice(
                  message: l10n.galleryError,
                  kind: GalleryNoticeKind.error,
                ),
                gap,
                GalleryNotice(
                  message: l10n.photoPreviewUnavailable,
                  kind: GalleryNoticeKind.unknown,
                ),
                gap,
                const GalleryPhotoPreview(),
                gap,
                const GalleryProgress(index: 2, total: 5),
                gap,
                GallerySessionCard(
                  title: l10n.reviewCount(3),
                  description: l10n.previewBody,
                  actionLabel: l10n.commonContinue,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
