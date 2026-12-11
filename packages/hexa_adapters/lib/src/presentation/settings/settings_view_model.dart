import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../../shared/serial_queue.dart';
import '../observable_view_model.dart';
import '../presentation_errors.dart';

/// The settings as the settings screen draws them.
@immutable
final class SettingsView {
  const SettingsView({
    required this.language,
    required this.soundMuted,
    required this.musicMuted,
    this.soundVolume = UserSettings.defaultSoundVolume,
    this.musicVolume = UserSettings.defaultMusicVolume,
    this.musicTrack = UserSettings.defaultMusicTrack,
    this.theme = UserSettings.defaultTheme,
  });

  /// The settings before anything is loaded: the device's language, with
  /// sound and music on at their usual volumes.
  static const SettingsView defaults = SettingsView(
    language: Optional.empty(),
    soundMuted: false,
    musicMuted: false,
  );

  /// The language code the player chose, or empty to follow the device.
  final Optional<String> language;

  final bool soundMuted;
  final bool musicMuted;

  /// The volume of the sound effects, from 0 to 100.
  final int soundVolume;

  /// The volume of the music, from 0 to 100.
  final int musicVolume;

  /// The id of the music track the player chose.
  final String musicTrack;

  /// The id of the theme the player chose.
  final String theme;

  /// A copy with [language] instead.
  SettingsView withLanguage(Optional<String> language) =>
      _copy(language: language);

  /// A copy with the sound effects [muted] or not.
  SettingsView withSoundMuted(bool muted) => _copy(soundMuted: muted);

  /// A copy with the music [muted] or not.
  SettingsView withMusicMuted(bool muted) => _copy(musicMuted: muted);

  /// A copy with the sound effects at [volume], kept within 0 to 100.
  SettingsView withSoundVolume(int volume) => _copy(soundVolume: _kept(volume));

  /// A copy with the music at [volume], kept within 0 to 100.
  SettingsView withMusicVolume(int volume) => _copy(musicVolume: _kept(volume));

  /// A copy with the music [track] instead.
  SettingsView withMusicTrack(String track) => _copy(musicTrack: track);

  /// A copy with the [theme] instead.
  SettingsView withTheme(String theme) => _copy(theme: theme);

  static int _kept(int volume) =>
      volume.clamp(UserSettings.minVolume, UserSettings.maxVolume);

  SettingsView _copy({
    Optional<String>? language,
    bool? soundMuted,
    bool? musicMuted,
    int? soundVolume,
    int? musicVolume,
    String? musicTrack,
    String? theme,
  }) => SettingsView(
    language: language ?? this.language,
    soundMuted: soundMuted ?? this.soundMuted,
    musicMuted: musicMuted ?? this.musicMuted,
    soundVolume: soundVolume ?? this.soundVolume,
    musicVolume: musicVolume ?? this.musicVolume,
    musicTrack: musicTrack ?? this.musicTrack,
    theme: theme ?? this.theme,
  );

  @override
  bool operator ==(Object other) =>
      other is SettingsView &&
      other.language == language &&
      other.soundMuted == soundMuted &&
      other.musicMuted == musicMuted &&
      other.soundVolume == soundVolume &&
      other.musicVolume == musicVolume &&
      other.musicTrack == musicTrack &&
      other.theme == theme;

  @override
  int get hashCode => Object.hash(
    language,
    soundMuted,
    musicMuted,
    soundVolume,
    musicVolume,
    musicTrack,
    theme,
  );
}

/// The settings screen: language, the two mute switches, the two volumes,
/// the music track, the theme and the reset of one game's progress.
///
/// Only one action runs at a time: while one is in flight, every other action
/// answers `busy` and does nothing. The audio settings (mutes, volumes and
/// track) are the exception: they move at once and their commands wait in a
/// queue, so however fast the player taps, the last change wins.
final class SettingsViewModel extends ObservableViewModel {
  SettingsViewModel({
    required this._getSettings,
    required this._changeLanguage,
    required this._setSoundMuted,
    required this._setMusicMuted,
    required this._setSoundVolume,
    required this._setMusicVolume,
    required this._chooseMusic,
    required this._chooseTheme,
    required this._resetProgress,
    required List<String> supportedLanguages,
    required List<String> musicTracks,
    required List<String> themes,
  }) : _supportedLanguages = List.unmodifiable(supportedLanguages),
       _musicTracks = List.unmodifiable(musicTracks),
       _themes = List.unmodifiable(themes);

  final List<String> _supportedLanguages;
  final List<String> _musicTracks;
  final List<String> _themes;

  /// The language codes the app has translations for. They come from the
  /// composition root, so a new translation needs no edit here.
  List<String> get supportedLanguages => _supportedLanguages;

  /// The ids of the music tracks the app has, in the order to show them.
  /// They come from the composition root, so a new track needs no edit here.
  List<String> get musicTracks => _musicTracks;

  /// The ids of the themes the app has, in the order to show them. They come
  /// from the composition root, so a new theme needs no edit here.
  List<String> get themes => _themes;

  final IQueryService<GetUserSettings, UserSettings> _getSettings;
  final ICommandService<ChangeLanguage, void> _changeLanguage;
  final ICommandService<SetSoundMuted, void> _setSoundMuted;
  final ICommandService<SetMusicMuted, void> _setMusicMuted;
  final ICommandService<SetSoundVolume, void> _setSoundVolume;
  final ICommandService<SetMusicVolume, void> _setMusicVolume;
  final ICommandService<ChooseMusic, void> _chooseMusic;
  final ICommandService<ChooseTheme, void> _chooseTheme;
  final ICommandService<ResetProgress, void> _resetProgress;

  SettingsView _state = SettingsView.defaults;

  /// The settings that are really saved. [_state] is ahead of them while an
  /// audio command is in flight.
  SettingsView _saved = SettingsView.defaults;

  bool _running = false;
  final SerialQueue _audioChanges = SerialQueue();
  int _audioChangesInFlight = 0;

  SettingsView get state => _state;

  Future<Result<SettingsView, AppError>> load() async {
    switch (await _getSettings.execute(const GetUserSettings())) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final settings):
        _saved = SettingsView(
          language: settings.language,
          soundMuted: settings.soundMuted,
          musicMuted: settings.musicMuted,
          soundVolume: settings.soundVolume,
          musicVolume: settings.musicVolume,
          musicTrack: settings.musicTrack,
          theme: settings.theme,
        );
        _state = _saved;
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
    return _run(() async {
      final answer = await _changeLanguage.execute(ChangeLanguage(code));
      if (answer.isSuccess) {
        _saved = _saved.withLanguage(code);
        _show(_saved);
      }
      return answer;
    });
  }

  Future<Result<void, AppError>> setSoundMuted(bool muted) => _change(
    () => _setSoundMuted.execute(SetSoundMuted(muted)),
    (view) => view.withSoundMuted(muted),
  );

  Future<Result<void, AppError>> setMusicMuted(bool muted) => _change(
    () => _setMusicMuted.execute(SetMusicMuted(muted)),
    (view) => view.withMusicMuted(muted),
  );

  /// Sets the volume of the sound effects, from 0 to 100.
  Future<Result<void, AppError>> setSoundVolume(int volume) => _change(
    () => _setSoundVolume.execute(SetSoundVolume(volume)),
    (view) => view.withSoundVolume(volume),
  );

  /// Sets the volume of the music, from 0 to 100.
  Future<Result<void, AppError>> setMusicVolume(int volume) => _change(
    () => _setMusicVolume.execute(SetMusicVolume(volume)),
    (view) => view.withMusicVolume(volume),
  );

  /// Chooses the music track with this id, one of [musicTracks].
  Future<Result<void, AppError>> chooseMusic(String track) => _change(
    () => _chooseMusic.execute(ChooseMusic(track)),
    (view) => view.withMusicTrack(track),
  );

  /// Chooses the theme with this id, one of [themes].
  Future<Result<void, AppError>> chooseTheme(String theme) => _run(() async {
    final answer = await _chooseTheme.execute(ChooseTheme(theme));
    if (answer.isSuccess) {
      _saved = _saved.withTheme(theme);
      _show(_saved);
    }
    return answer;
  });

  /// Deletes the progress of [gameId] on this device. The settings do not
  /// change, so the screen reads the answer: a success, or the failure to
  /// show (for example `storage-unavailable`). It is the way out when that
  /// progress cannot be read.
  Future<Result<void, AppError>> resetProgress(GameId gameId) =>
      _run(() => _resetProgress.execute(ResetProgress(gameId)));

  /// Moves the control at once, then runs [command] after the audio commands
  /// before it. When the last one ends, the controls show what was really
  /// saved, so a command that failed moves its control back.
  Future<Result<void, AppError>> _change(
    Future<Result<void, AppError>> Function() command,
    SettingsView Function(SettingsView view) change,
  ) async {
    if (_running) {
      return const Failure(PresentationErrors.busy);
    }
    _audioChangesInFlight++;
    _show(change(_state));
    try {
      // The saved view changes inside the queue, so it follows the order of
      // the commands and not the order in which the callers wake up.
      return await _audioChanges.add(() async {
        final answer = await command();
        if (answer.isSuccess) {
          _saved = change(_saved);
        }
        return answer;
      });
    } finally {
      _audioChangesInFlight--;
      if (_audioChangesInFlight == 0) {
        _show(_saved);
      }
    }
  }

  void _show(SettingsView view) {
    if (view != _state) {
      _state = view;
      notifyListeners();
    }
  }

  /// Runs one action, or answers `busy` without running it when another
  /// action is in flight.
  Future<Result<void, AppError>> _run(
    Future<Result<void, AppError>> Function() action,
  ) async {
    if (_running || _audioChangesInFlight > 0) {
      return const Failure(PresentationErrors.busy);
    }
    _running = true;
    try {
      return await action();
    } finally {
      _running = false;
    }
  }
}
