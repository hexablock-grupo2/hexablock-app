import '../common/app_error.dart';
import '../common/result.dart';
import 'settings_ports.dart';
import 'settings_view.dart';

/// Error codes of [SettingsViewModel] failures.
abstract final class SettingsErrorCodes {
  static const String unsupportedLanguage = 'unsupported-language';
}

/// Settings screen view model with the v0 `SettingsViewModel` signatures:
/// [changeLanguage] and [setMuted] (sound effects). [setMusicMuted] and the
/// [settings] query are added in the same style because the screen has a
/// separate music switch and shows the saved values.
class SettingsViewModel {
  SettingsViewModel({required this.store, required this.audio});

  /// Languages the app ships (statement §5.1.11).
  static const List<String> supportedLanguages = ['es', 'en'];

  final ISettingsStore store;
  final IAudioControl audio;

  /// The saved settings.
  Future<Result<SettingsView, AppError>> settings() async =>
      Success(await store.load());

  /// [code] is `es`, `en`, or null to follow the device language (the
  /// "Automatic" option; the v0 parameter is a non-null `String`).
  Future<Result<void, AppError>> changeLanguage(String? code) async {
    if (code != null && !supportedLanguages.contains(code)) {
      return Failure(
        AppError(
          SettingsErrorCodes.unsupportedLanguage,
          'Language $code is not supported',
        ),
      );
    }
    final current = await store.load();
    await store.save(current.withLanguage(code));
    return const Success(null);
  }

  /// Mutes or unmutes the sound effects.
  Future<Result<void, AppError>> setMuted(bool muted) async {
    audio.setSoundMuted(muted);
    final current = await store.load();
    await store.save(current.withSoundMuted(muted));
    return const Success(null);
  }

  /// Mutes or unmutes the background music.
  Future<Result<void, AppError>> setMusicMuted(bool muted) async {
    audio.setMusicMuted(muted);
    final current = await store.load();
    await store.save(current.withMusicMuted(muted));
    return const Success(null);
  }

  /// Switches between dark (`true`) and light (`false`) theme mode.
  Future<Result<void, AppError>> setDarkMode(bool isDark) async {
    final current = await store.load();
    await store.save(current.withDarkMode(isDark));
    return const Success(null);
  }
}
