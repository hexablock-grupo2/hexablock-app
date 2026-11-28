import '../observable_view_model.dart';
import 'settings_ports.dart';
import 'settings_view.dart';

/// Settings screen view model: language and mute switches.
class SettingsViewModel extends ObservableViewModel {
  SettingsViewModel({required this.store, required this.audio});

  /// Languages the app ships (statement §5.1.11).
  static const List<String> supportedLanguages = ['es', 'en'];

  final ISettingsStore store;
  final IAudioControl audio;
  SettingsView _settings = const SettingsView();
  bool _loaded = false;

  SettingsView get settings => _settings;
  bool get isLoaded => _loaded;

  /// Reads the saved settings and applies the mute switches to the audio.
  Future<void> load() async {
    _settings = await store.load();
    audio
      ..setSoundMuted(_settings.soundMuted)
      ..setMusicMuted(_settings.musicMuted);
    _loaded = true;
    notify();
  }

  /// [code] is `es`, `en`, or null to follow the device language.
  Future<void> setLanguage(String? code) async {
    if (code != null && !supportedLanguages.contains(code)) {
      throw ArgumentError.value(code, 'code', 'Unsupported language');
    }
    await _update(_settings.withLanguage(code));
  }

  Future<void> setSoundMuted(bool muted) async {
    audio.setSoundMuted(muted);
    await _update(_settings.withSoundMuted(muted));
  }

  Future<void> setMusicMuted(bool muted) async {
    audio.setMusicMuted(muted);
    await _update(_settings.withMusicMuted(muted));
  }

  Future<void> _update(SettingsView next) async {
    _settings = next;
    notify();
    await store.save(next);
  }
}
