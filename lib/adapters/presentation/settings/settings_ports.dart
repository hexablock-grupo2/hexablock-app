import 'settings_view.dart';

/// Port: where the settings are kept (v0 `ISettingsRepository`). Implemented
/// in memory for now; a persistent adapter needs `shared_preferences` (team
/// approval for the dependency).
abstract interface class ISettingsStore {
  Future<SettingsView> load();
  Future<void> save(SettingsView settings);
}

/// Port: the audio subsystem as the settings see it (v0 `IAudioControl`).
/// A real adapter needs an audio package (team approval for the dependency).
abstract interface class IAudioControl {
  void setSoundMuted(bool muted);
  void setMusicMuted(bool muted);
}
