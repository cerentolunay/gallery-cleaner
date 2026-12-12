import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../l10n/gallery_localizations.dart';
import '../../../shared/widgets/gallery_components.dart';
import '../application/preferences_controller.dart';
import '../domain/app_preferences.dart';
import '../preferences_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({
    required this.onBack,
    required this.onPermission,
    this.onHistory,
    super.key,
  });
  final VoidCallback onBack, onPermission;
  final VoidCallback? onHistory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = GalleryLocalizations.of(context);
    final preferences = ref.watch(preferencesControllerProvider);
    final controller = ref.read(preferencesControllerProvider.notifier);
    final value = preferences.value;
    final enabled =
        value != null && !preferences.loading && !preferences.saving;
    final children = <Widget>[];
    if (preferences.loading) {
      children.add(GalleryLoadingIndicator(label: l10n.settingsLoading));
    }
    if (preferences.saving) {
      children.add(GalleryNotice(message: l10n.settingsSaving, announce: true));
    }
    if (preferences.failure != null) {
      children.addAll([
        GalleryNotice(
          message: preferences.problem == PreferencesProblem.saveFailed
              ? l10n.settingsSaveError
              : l10n.settingsLoadError,
          kind: GalleryNoticeKind.error,
          announce: true,
        ),
        GalleryAction(
          label: l10n.commonRetry,
          kind: GalleryActionKind.secondary,
          onPressed: preferences.loading || preferences.saving
              ? null
              : () => controller.load(),
        ),
      ]);
    }
    if (value != null) {
      children.addAll([
        Semantics(
          header: true,
          child: Text(
            l10n.settingsTheme,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        RadioGroup<AppTheme>(
          groupValue: value.theme,
          onChanged: (theme) {
            if (enabled && theme != null) controller.setTheme(theme);
          },
          child: Column(
            children: [
              for (final theme in AppTheme.values)
                RadioListTile<AppTheme>(
                  value: theme,
                  enabled: enabled,
                  selected: theme == value.theme,
                  title: Text(switch (theme) {
                    AppTheme.system => l10n.themeSystem,
                    AppTheme.light => l10n.themeLight,
                    AppTheme.dark => l10n.themeDark,
                  }),
                ),
            ],
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            l10n.settingsLanguage,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        RadioGroup<AppLanguage>(
          groupValue: value.language,
          onChanged: (language) {
            if (enabled && language != null) controller.setLanguage(language);
          },
          child: Column(
            children: [
              for (final language in AppLanguage.values)
                RadioListTile<AppLanguage>(
                  value: language,
                  enabled: enabled,
                  selected: language == value.language,
                  title: Text(switch (language) {
                    AppLanguage.system => l10n.settingsLanguageSystem,
                    AppLanguage.tr => l10n.settingsLanguageTurkish,
                    AppLanguage.en => l10n.settingsLanguageEnglish,
                  }),
                ),
            ],
          ),
        ),
      ]);
    }
    children.addAll([
      GalleryNotice(
        message: l10n.settingsFavoriteProtection,
        kind: GalleryNoticeKind.protected,
      ),
      GalleryNotice(message: l10n.settingsPrivacy),
      GalleryNotice(message: l10n.settingsHistoryRetention),
      if (onHistory != null)
        GalleryAction(
          label: l10n.homeHistory,
          kind: GalleryActionKind.secondary,
          onPressed: onHistory,
        ),
      GalleryAction(
        label: l10n.permissionTitle,
        kind: GalleryActionKind.secondary,
        onPressed: onPermission,
      ),
      GalleryAction(
        label: l10n.commonBack,
        kind: GalleryActionKind.secondary,
        onPressed: onBack,
      ),
    ]);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.settingsTitle),
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: l10n.commonBack,
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 608),
              child: SingleChildScrollView(
                padding: EdgeInsets.all(GalleryLayout.inset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = 0; index < children.length; index++) ...[
                      if (index > 0) SizedBox(height: GalleryLayout.gap),
                      children[index],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
