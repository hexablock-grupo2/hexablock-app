/// User preferences as the settings screen shows them.
final class SettingsView {
  const SettingsView({
    this.languageCode,
    this.soundMuted = false,
    this.musicMuted = false,
  });

  /// `es`, `en`, or null to follow the device language.
  final String? languageCode;
  final bool soundMuted;
  final bool musicMuted;

  SettingsView withLanguage(String? code) => SettingsView(
    languageCode: code,
    soundMuted: soundMuted,
    musicMuted: musicMuted,
  );

  SettingsView withSoundMuted(bool muted) => SettingsView(
    languageCode: languageCode,
    soundMuted: muted,
    musicMuted: musicMuted,
  );

  SettingsView withMusicMuted(bool muted) => SettingsView(
    languageCode: languageCode,
    soundMuted: soundMuted,
    musicMuted: muted,
  );
}
