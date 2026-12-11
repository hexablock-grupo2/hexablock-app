import 'package:hexa_application/hexa_application.dart';

import 'sound_player.dart';

/// The one place that decides what is heard (Facade): it drives the music
/// player and the effects player and keeps each one's mute, volume and the
/// music track.
///
/// Muting stops what is playing. Unmuting the music starts it again only if
/// the music was started, so unmuting before the app asked for music is
/// silent. Choosing a track while the music is muted only remembers it.
///
/// A player that fails never stops the game or the settings: the failure is
/// swallowed here, the only place that does it. Layer 4 can observe failures
/// with a decorator over [ISoundPlayer], so no logging is needed here.
final class AudioFacade implements IAudioControl {
  AudioFacade({
    required this._music,
    required this._effects,
    this._musicTrack = UserSettings.defaultMusicTrack,
  });

  final ISoundPlayer _music;
  final ISoundPlayer _effects;

  /// The id of the track the music plays, or will play when it starts.
  String _musicTrack;

  bool _soundMuted = false;
  bool _musicMuted = false;
  bool _musicStarted = false;

  /// The last try to play the music failed, so the same track may be chosen
  /// again.
  bool _musicFailed = false;

  /// Starts the music in a loop, unless it is muted. If it is, it starts
  /// when it is unmuted. Starting music that already started does nothing.
  Future<void> startMusic() async {
    if (_musicStarted) {
      return;
    }
    _musicStarted = true;
    if (!_musicMuted) {
      await _playMusic();
    }
  }

  /// Loads the effects [sounds] of a game that opens, so the first one is not
  /// late. Loads nothing while the effects are muted.
  Future<void> prepareEffects(Set<String> sounds) async {
    if (!_soundMuted) {
      await _safely(() => _effects.prepare(sounds));
    }
  }

  /// Plays [sound] as an effect. Plays nothing while the effects are muted.
  Future<void> playEffect(String sound) async {
    if (!_soundMuted) {
      await _safely(() => _effects.play(sound));
    }
  }

  @override
  Future<void> setSoundMuted(bool muted) async {
    if (muted == _soundMuted) {
      return;
    }
    _soundMuted = muted;
    if (muted) {
      await _safely(_effects.stop);
    }
  }

  @override
  Future<void> setMusicMuted(bool muted) async {
    if (muted == _musicMuted) {
      return;
    }
    _musicMuted = muted;
    if (muted) {
      await _safely(_music.stop);
    } else if (_musicStarted) {
      await _playMusic();
    }
  }

  @override
  Future<void> setSoundVolume(int volume) =>
      _safely(() => _effects.setVolume(_levelOf(volume)));

  @override
  Future<void> setMusicVolume(int volume) =>
      _safely(() => _music.setVolume(_levelOf(volume)));

  @override
  Future<void> chooseMusic(String track) async {
    if (track == _musicTrack && !_musicFailed) {
      return;
    }
    _musicTrack = track;
    if (_musicStarted && !_musicMuted) {
      await _playMusic();
    }
  }

  Future<void> _playMusic() async {
    _musicFailed = !await _safely(() => _music.loop(_musicTrack));
  }

  /// A setting from 0 to 100 as a level from 0 to 1.
  double _levelOf(int volume) => volume / UserSettings.maxVolume;

  /// Whether [call] worked. A sound that cannot play is not worth failing for.
  Future<bool> _safely(Future<void> Function() call) async {
    try {
      await call();
      return true;
    } on Object {
      return false;
    }
  }
}
