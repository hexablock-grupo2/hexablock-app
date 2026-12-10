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

/// The settings screen: language, the two mute switches and the reset of one
/// game's progress.
///
/// Only one action runs at a time: while one is in flight, every other action
/// answers `busy` and does nothing. The mute switches are the exception: they
/// move at once and their commands wait in a queue, so however fast the player
/// taps, the last tap wins.
final class SettingsViewModel extends ObservableViewModel {
  SettingsViewModel({
    required this._getSettings,
    required this._changeLanguage,
    required this._setSoundMuted,
    required this._setMusicMuted,
    required this._resetProgress,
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
  final ICommandService<ResetProgress, void> _resetProgress;

  SettingsView _state = SettingsView.defaults;

  /// The settings that are really saved. [_state] is ahead of them while a
  /// mute command is in flight.
  SettingsView _saved = SettingsView.defaults;

  bool _running = false;
  final SerialQueue _mutes = SerialQueue();
  int _mutesInFlight = 0;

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

  Future<Result<void, AppError>> setSoundMuted(bool muted) => _mute(
    () => _setSoundMuted.execute(SetSoundMuted(muted)),
    (view) => view.withSoundMuted(muted),
  );

  Future<Result<void, AppError>> setMusicMuted(bool muted) => _mute(
    () => _setMusicMuted.execute(SetMusicMuted(muted)),
    (view) => view.withMusicMuted(muted),
  );

  /// Deletes the progress of [gameId] on this device. The settings do not
  /// change, so the screen reads the answer: a success, or the failure to
  /// show (for example `storage-unavailable`). It is the way out when that
  /// progress cannot be read.
  Future<Result<void, AppError>> resetProgress(GameId gameId) =>
      _run(() => _resetProgress.execute(ResetProgress(gameId)));

  /// Moves the switch at once, then runs [command] after the mute commands
  /// before it. When the last one ends, the switches show what was really
  /// saved, so a command that failed moves its switch back.
  Future<Result<void, AppError>> _mute(
    Future<Result<void, AppError>> Function() command,
    SettingsView Function(SettingsView view) change,
  ) async {
    if (_running) {
      return const Failure(PresentationErrors.busy);
    }
    _mutesInFlight++;
    _show(change(_state));
    try {
      final answer = await _mutes.add(command);
      if (answer.isSuccess) {
        _saved = change(_saved);
      }
      return answer;
    } finally {
      _mutesInFlight--;
      if (_mutesInFlight == 0) {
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
    if (_running || _mutesInFlight > 0) {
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
