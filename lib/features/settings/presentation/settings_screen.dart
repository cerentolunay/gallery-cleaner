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
    final value = preferences.value;
    final enabled =
        value != null && !preferences.loading && !preferences.saving;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.settingsTitle),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 608),
              child: SingleChildScrollView(
                padding: EdgeInsets.all(GalleryLayout.inset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PreferenceFeedback(state: preferences),
                    _SettingsGroup(
                      title: l10n.settingsPreferences,
                      children: [
                        _SettingsRow(
                          key: const ValueKey('settings-theme'),
                          icon: Icons.brightness_6_outlined,
                          title: l10n.settingsTheme,
                          subtitle: value == null
                              ? null
                              : _themeLabel(value.theme, l10n),
                          onTap: enabled
                              ? () => _showPreferences(context, theme: true)
                              : null,
                        ),
                        _SettingsRow(
                          key: const ValueKey('settings-language'),
                          icon: Icons.language_rounded,
                          title: l10n.settingsLanguage,
                          subtitle: value == null
                              ? null
                              : _languageLabel(value.language, l10n),
                          onTap: enabled
                              ? () => _showPreferences(context, theme: false)
                              : null,
                        ),
                      ],
                    ),
                    SizedBox(height: GalleryLayout.gap),
                    _SettingsGroup(
                      title: l10n.settingsManage,
                      children: [
                        _SettingsRow(
                          icon: Icons.photo_library_outlined,
                          title: l10n.permissionTitle,
                          onTap: onPermission,
                        ),
                        _SettingsRow(
                          icon: Icons.storage_rounded,
                          title: l10n.settingsAppData,
                          onTap: () => _showInformation(
                            context,
                            title: l10n.settingsAppData,
                            messages: [l10n.settingsHistoryRetention],
                            actionLabel: onHistory == null
                                ? null
                                : l10n.homeHistory,
                            onAction: onHistory,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: GalleryLayout.gap),
                    _SettingsGroup(
                      title: l10n.settingsInformation,
                      children: [
                        _SettingsRow(
                          icon: Icons.shield_outlined,
                          title: l10n.settingsPrivacyTitle,
                          onTap: () => _showInformation(
                            context,
                            title: l10n.settingsPrivacyTitle,
                            messages: [
                              l10n.settingsPrivacy,
                              l10n.settingsFavoriteProtection,
                            ],
                          ),
                        ),
                        _SettingsRow(
                          icon: Icons.info_outline_rounded,
                          title: l10n.settingsAbout,
                          onTap: () => _showInformation(
                            context,
                            title: l10n.settingsAbout,
                            messages: [l10n.appTitle, l10n.settingsAboutBody],
                            licenses: true,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: GalleryLayout.gap),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showPreferences(BuildContext context, {required bool theme}) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PreferenceSheet(theme: theme),
    );
  }

  void _showInformation(
    BuildContext context, {
    required String title,
    required List<String> messages,
    String? actionLabel,
    VoidCallback? onAction,
    bool licenses = false,
  }) {
    final l10n = GalleryLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        actionsOverflowButtonSpacing: GalleryLayout.controlGap,
        scrollable: true,
        title: Text(title),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < messages.length; index++) ...[
              if (index > 0) SizedBox(height: GalleryLayout.gap),
              Text(messages[index]),
            ],
          ],
        ),
        actions: [
          if (licenses)
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                showLicensePage(
                  context: context,
                  applicationName: l10n.appTitle,
                );
              },
              child: Text(l10n.settingsLicenses),
            ),
          if (onAction != null && actionLabel != null)
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                onAction();
              },
              child: Text(actionLabel),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.commonClose),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsets.only(
          left: GalleryLayout.controlGap,
          bottom: GalleryLayout.controlGap,
        ),
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: GalleryPalette.of(context)['muted'],
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      Material(
        color: GalleryPalette.of(context)['surface'],
        borderRadius: BorderRadius.circular(GalleryLayout.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: GalleryLayout.inset,
                  ),
                  child: const Divider(height: 1),
                ),
              children[index],
            ],
          ],
        ),
      ),
    ],
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    super.key,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.symmetric(
      horizontal: GalleryLayout.inset,
      vertical: GalleryLayout.controlGap,
    ),
    minLeadingWidth: 24,
    leading: ExcludeSemantics(
      child: Icon(icon, color: GalleryPalette.of(context)['primary']),
    ),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: const ExcludeSemantics(child: Icon(Icons.chevron_right_rounded)),
    enabled: onTap != null,
    onTap: onTap,
  );
}

class _PreferenceSheet extends ConsumerWidget {
  const _PreferenceSheet({required this.theme});
  final bool theme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = GalleryLocalizations.of(context);
    final preferences = ref.watch(preferencesControllerProvider);
    final controller = ref.read(preferencesControllerProvider.notifier);
    final value = preferences.value;
    final enabled =
        value != null && !preferences.loading && !preferences.saving;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          GalleryLayout.inset,
          0,
          GalleryLayout.inset,
          GalleryLayout.inset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                theme ? l10n.settingsTheme : l10n.settingsLanguage,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            SizedBox(height: GalleryLayout.controlGap),
            _PreferenceFeedback(state: preferences),
            if (value != null && theme)
              RadioGroup<AppTheme>(
                groupValue: value.theme,
                onChanged: (selection) {
                  if (enabled && selection != null) {
                    controller.setTheme(selection);
                  }
                },
                child: Column(
                  children: [
                    for (final option in AppTheme.values)
                      RadioListTile<AppTheme>(
                        value: option,
                        enabled: enabled,
                        selected: option == value.theme,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_themeLabel(option, l10n)),
                      ),
                  ],
                ),
              ),
            if (value != null && !theme)
              RadioGroup<AppLanguage>(
                groupValue: value.language,
                onChanged: (selection) {
                  if (enabled && selection != null) {
                    controller.setLanguage(selection);
                  }
                },
                child: Column(
                  children: [
                    for (final option in AppLanguage.values)
                      RadioListTile<AppLanguage>(
                        value: option,
                        enabled: enabled,
                        selected: option == value.language,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_languageLabel(option, l10n)),
                      ),
                  ],
                ),
              ),
            SizedBox(height: GalleryLayout.controlGap),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.commonClose),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreferenceFeedback extends ConsumerWidget {
  const _PreferenceFeedback({required this.state});
  final PreferencesState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = GalleryLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.loading) ...[
          Center(child: GalleryLoadingIndicator(label: l10n.settingsLoading)),
          SizedBox(height: GalleryLayout.gap),
        ],
        if (state.saving) ...[
          GalleryNotice(message: l10n.settingsSaving, announce: true),
          SizedBox(height: GalleryLayout.gap),
        ],
        if (state.failure != null) ...[
          GalleryNotice(
            message: state.problem == PreferencesProblem.saveFailed
                ? l10n.settingsSaveError
                : l10n.settingsLoadError,
            kind: GalleryNoticeKind.error,
            announce: true,
          ),
          SizedBox(height: GalleryLayout.controlGap),
          GalleryAction(
            label: l10n.commonRetry,
            kind: GalleryActionKind.secondary,
            onPressed: state.loading || state.saving
                ? null
                : () => ref.read(preferencesControllerProvider.notifier).load(),
          ),
          SizedBox(height: GalleryLayout.gap),
        ],
      ],
    );
  }
}

String _themeLabel(AppTheme theme, GalleryLocalizations l10n) =>
    switch (theme) {
      AppTheme.system => l10n.themeSystem,
      AppTheme.light => l10n.themeLight,
      AppTheme.dark => l10n.themeDark,
    };

String _languageLabel(AppLanguage language, GalleryLocalizations l10n) =>
    switch (language) {
      AppLanguage.system => l10n.settingsLanguageSystem,
      AppLanguage.tr => l10n.settingsLanguageTurkish,
      AppLanguage.en => l10n.settingsLanguageEnglish,
    };
