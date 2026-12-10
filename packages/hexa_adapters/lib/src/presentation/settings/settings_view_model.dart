import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../observable_view_model.dart';
import '../presentation_errors.dart';

/// The settings as the settings screen draws them.
@immutable
final class SettingsView {
  const SettingsView({
    required this.language,
    required this.soundMuted,
    required this.musicMuted,
  });

  /// The settings before anything is loaded: the device's language, with
  /// sound and music on.
  static const SettingsView defaults = SettingsView(
    language: Optional.empty(),
    soundMuted: false,
    musicMuted: false,
  );

  /// The language code the player chose, or empty to follow the device.
  final Optional<String> language;

  final bool soundMuted;
  final bool musicMuted;

  /// A copy with [language] instead.
  SettingsView withLanguage(Optional<String> language) => SettingsView(
    language: language,
    soundMuted: soundMuted,
    musicMuted: musicMuted,
  );

  /// A copy with the sound effects [muted] or not.
  SettingsView withSoundMuted(bool muted) => SettingsView(
    language: language,
    soundMuted: muted,
    musicMuted: musicMuted,
  );

  /// A copy with the music [muted] or not.
  SettingsView withMusicMuted(bool muted) => SettingsView(
    language: language,
    soundMuted: soundMuted,
    musicMuted: muted,
  );

  @override
  bool operator ==(Object other) =>
      other is SettingsView &&
      other.language == language &&
      other.soundMuted == soundMuted &&
      other.musicMuted == musicMuted;

  @override
  int get hashCode => Object.hash(language, soundMuted, musicMuted);
}

/// The settings screen: language and the two mute switches.
final class SettingsViewModel extends ObservableViewModel {
  SettingsViewModel({
    required this._getSettings,
    required this._changeLanguage,
    required this._setSoundMuted,
    required this._setMusicMuted,
    required List<String> supportedLanguages,
  }) : _supportedLanguages = List.unmodifiable(supportedLanguages);

  final List<String> _supportedLanguages;

  /// The language codes the app has translations for. They come from the
  /// composition root, so a new translation needs no edit here.
  List<String> get supportedLanguages => _supportedLanguages;

  final IQueryService<GetUserSettings, UserSettings> _getSettings;
  final ICommandService<ChangeLanguage, void> _changeLanguage;
  final ICommandService<SetSoundMuted, void> _setSoundMuted;
  final ICommandService<SetMusicMuted, void> _setMusicMuted;

  SettingsView _state = SettingsView.defaults;

  SettingsView get state => _state;

  Future<Result<SettingsView, AppError>> load() async {
    switch (await _getSettings.execute(const GetUserSettings())) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final settings):
        _state = SettingsView(
          language: settings.language,
          soundMuted: settings.soundMuted,
          musicMuted: settings.musicMuted,
        );
        notifyListeners();
        return Success(_state);
    }
  }

  /// Changes the language to [code], or back to the device's when empty. A
  /// code with no translation fails with `unsupported-language`.
  Future<Result<void, AppError>> changeLanguage(Optional<String> code) async {
    if (code case Present(value: final language)) {
      if (!_supportedLanguages.contains(language)) {
        return const Failure(PresentationErrors.unsupportedLanguage);
      }
    }
    return _apply(
      _changeLanguage.execute(ChangeLanguage(code)),
      () => _state.withLanguage(code),
    );
  }

  Future<Result<void, AppError>> setSoundMuted(bool muted) => _apply(
    _setSoundMuted.execute(SetSoundMuted(muted)),
    () => _state.withSoundMuted(muted),
  );

  Future<Result<void, AppError>> setMusicMuted(bool muted) => _apply(
    _setMusicMuted.execute(SetMusicMuted(muted)),
    () => _state.withMusicMuted(muted),
  );

  /// Shows the new settings only when the command worked.
  Future<Result<void, AppError>> _apply(
    Future<Result<void, AppError>> command,
    SettingsView Function() changed,
  ) async {
    final answer = await command;
    if (answer.isSuccess) {
      _state = changed();
      notifyListeners();
    }
    return answer;
  }
}
