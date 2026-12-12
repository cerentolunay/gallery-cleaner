/// Persisted product preferences contain no Flutter or platform dependencies.
enum AppTheme { system, light, dark }

enum AppLanguage {
  system,
  tr,
  en;

  String? get code => this == system ? null : name;
}

final class AppPreferences {
  const AppPreferences({
    this.theme = AppTheme.system,
    this.language = AppLanguage.system,
    this.welcomeCompleted = false,
  });

  final AppTheme theme;
  final AppLanguage language;
  final bool welcomeCompleted;

  AppPreferences copyWith({
    AppTheme? theme,
    AppLanguage? language,
    bool? welcomeCompleted,
  }) => AppPreferences(
    theme: theme ?? this.theme,
    language: language ?? this.language,
    welcomeCompleted: welcomeCompleted ?? this.welcomeCompleted,
  );

  @override
  bool operator ==(Object other) =>
      other is AppPreferences &&
      other.theme == theme &&
      other.language == language &&
      other.welcomeCompleted == welcomeCompleted;

  @override
  int get hashCode => Object.hash(theme, language, welcomeCompleted);
}
