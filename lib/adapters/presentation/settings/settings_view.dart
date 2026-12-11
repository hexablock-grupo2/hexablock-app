/// User preferences as the settings screen shows them.
final class SettingsView {
  const SettingsView({
    this.languageCode,
    this.soundMuted = false,
    this.musicMuted = false,
    this.isDark = true,
  });

  /// `es`, `en`, or null to follow the device language.
  final String? languageCode;
  final bool soundMuted;
  final bool musicMuted;

  /// True for dark theme, false for light theme.
  final bool isDark;

  SettingsView withLanguage(String? code) => SettingsView(
    languageCode: code,
    soundMuted: soundMuted,
    musicMuted: musicMuted,
    isDark: isDark,
  );

  SettingsView withSoundMuted(bool muted) => SettingsView(
    languageCode: languageCode,
    soundMuted: muted,
    musicMuted: musicMuted,
    isDark: isDark,
  );

  SettingsView withMusicMuted(bool muted) => SettingsView(
    languageCode: languageCode,
    soundMuted: soundMuted,
    musicMuted: muted,
    isDark: isDark,
  );

  SettingsView withDarkMode(bool dark) => SettingsView(
    languageCode: languageCode,
    soundMuted: soundMuted,
    musicMuted: musicMuted,
    isDark: dark,
  );
}
