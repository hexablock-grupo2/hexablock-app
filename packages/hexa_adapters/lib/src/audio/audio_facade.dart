import 'package:hexa_application/hexa_application.dart';

import 'sound_player.dart';

/// The one place that decides what is heard (Facade): it drives the music
/// player and the effects player and keeps each one's mute.
///
/// Muting stops what is playing. Unmuting the music starts it again only if
/// the music was started, so unmuting before the app asked for music is
/// silent.
///
/// A player that fails never stops the game or the settings: the failure is
/// swallowed here, the only place that does it. Layer 4 can observe failures
/// with a decorator over [ISoundPlayer], so no logging is needed here.
final class AudioFacade implements IAudioControl {
  AudioFacade({
    required this._music,
    required this._effects,
    this._musicSound = defaultMusicSound,
  });

  /// The id of the background music.
  static const String defaultMusicSound = 'music';

  final ISoundPlayer _music;
  final ISoundPlayer _effects;
  final String _musicSound;

  bool _soundMuted = false;
  bool _musicMuted = false;
  bool _musicStarted = false;

  /// Starts the music in a loop, unless it is muted. If it is, it starts
  /// when it is unmuted. Starting music that already started does nothing.
  Future<void> startMusic() async {
    if (_musicStarted) {
      return;
    }
    _musicStarted = true;
    if (!_musicMuted) {
      await _safely(() => _music.loop(_musicSound));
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
      await _safely(() => _music.loop(_musicSound));
    }
  }

  Future<void> _safely(Future<void> Function() call) async {
    try {
      await call();
    } on Object {
      // A sound that cannot play is not worth failing for.
    }
  }
}
