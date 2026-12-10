import 'package:hexa_adapters/hexa_adapters.dart';

import 'audio_backend.dart';
import 'audio_lifecycle_observer.dart';

/// Plays sounds by id: it finds the bundled file of each id and gives it to an
/// [AudioBackend].
///
/// An id with no file throws [ArgumentError], and so does a failure of the
/// device. `AudioFacade` is the one place that swallows them, so the game
/// never stops for a sound.
///
/// While it is paused (the app is hidden) it plays no effect and starts no
/// loop, and remembers a loop that was asked for, so [resume] plays it. The
/// mute of `AudioFacade` is never touched: a loop that was stopped while the
/// app was hidden is not played by [resume].
final class PluginSoundPlayer implements ISoundPlayer, PausableSound {
  PluginSoundPlayer(this._backend, this._fileOf);

  /// The player of the sound effects: the id `place` is the file
  /// `assets/audio/sfx/place.wav`.
  PluginSoundPlayer.effects(AudioBackend backend) : this(backend, effectFileOf);

  /// The player of the background music: the id `music` is the file
  /// `assets/audio/music/loop.wav`.
  PluginSoundPlayer.music(AudioBackend backend) : this(backend, musicFileOf);

  /// The id of the background music, the one `AudioFacade` asks for.
  static const String musicId = AudioFacade.defaultMusicSound;

  static const String _effectFolder = 'assets/audio/sfx';
  static const String _musicFile = 'assets/audio/music/loop.wav';
  static final RegExp _effectId = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

  final AudioBackend _backend;
  final String Function(String id) _fileOf;

  /// The file of the effect [id], or [ArgumentError] when [id] is not a name
  /// made of lowercase words joined by hyphens.
  static String effectFileOf(String id) {
    if (!_effectId.hasMatch(id)) {
      throw ArgumentError.value(id, 'sound', 'is not a valid sound id');
    }
    return '$_effectFolder/$id.wav';
  }

  /// The file of the music [id], or [ArgumentError] when it is not
  /// [musicId].
  static String musicFileOf(String id) {
    if (id != musicId) {
      throw ArgumentError.value(id, 'sound', 'is not the music id');
    }
    return _musicFile;
  }

  bool _paused = false;

  /// The loop asked for while paused, to play when [resume] comes.
  String? _pendingLoop;

  @override
  Future<void> play(String sound) async {
    final file = _fileOf(sound);
    if (!_paused) {
      await _backend.playOnce(file);
    }
  }

  @override
  Future<void> loop(String sound) async {
    final file = _fileOf(sound);
    if (_paused) {
      _pendingLoop = file;
    } else {
      await _backend.playLooped(file);
    }
  }

  @override
  Future<void> stop() async {
    _pendingLoop = null;
    await _backend.stop();
  }

  @override
  Future<void> pause() async {
    if (!_paused) {
      _paused = true;
      await _backend.pause();
    }
  }

  @override
  Future<void> resume() async {
    if (_paused) {
      _paused = false;
      final pending = _pendingLoop;
      _pendingLoop = null;
      if (pending == null) {
        await _backend.resume();
      } else {
        await _backend.playLooped(pending);
      }
    }
  }
}
