import 'package:hexa_adapters/hexa_adapters.dart';

import 'audio_backend.dart';
import 'audio_lifecycle_observer.dart';
import 'music_tracks.dart';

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
  PluginSoundPlayer(this._backend, this._fileOf, {this._levelOf = _fullLevel});

  /// The player of the sound effects: the id `place` is the file
  /// `assets/audio/sfx/place.wav`.
  PluginSoundPlayer.effects(AudioBackend backend) : this(backend, effectFileOf);

  /// The player of the background music: the id of a track, such as
  /// `guitar`, is its file under `assets/audio/music`. An id that is not a
  /// track plays the first one. Each track has its own top level.
  PluginSoundPlayer.music(AudioBackend backend)
    : this(backend, musicFileOf, levelOf: MusicTracks.levelOf);

  static const String _effectFolder = 'assets/audio/sfx';
  static final RegExp _effectId = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

  static double _fullLevel(String id) => 1.0;

  final AudioBackend _backend;
  final String Function(String id) _fileOf;

  /// How loud, from 0 to 1, a sound may be at the top of the volume bar.
  final double Function(String id) _levelOf;

  /// The volume the player asked for, from 0 to 1.
  double _volume = 1.0;

  /// The id of the last loop, whose level applies to the volume.
  String _loopId = '';

  /// The file of the effect [id], or [ArgumentError] when [id] is not a name
  /// made of lowercase words joined by hyphens.
  static String effectFileOf(String id) {
    if (!_effectId.hasMatch(id)) {
      throw ArgumentError.value(id, 'sound', 'is not a valid sound id');
    }
    return '$_effectFolder/$id.wav';
  }

  /// The file of the music track [id], or the first track's when [id] is not
  /// a track.
  static String musicFileOf(String id) => MusicTracks.of(id).file;

  bool _paused = false;

  /// The last [resume] failed, so the next one tries again.
  bool _resumeFailed = false;

  /// The loop asked for while paused, to play when [resume] comes.
  String? _pendingLoop;

  /// Grows at every [loop] and [stop]. A [resume] that fails is only tried
  /// again if nothing newer arrived while it was running.
  int _changes = 0;

  @override
  Future<void> prepare(Set<String> sounds) async =>
      _backend.prepare(sounds.map(_fileOf).toList());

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
    _changes++;
    _loopId = sound;
    await _backend.setVolume(_volume * _levelOf(sound));
    if (_paused) {
      _pendingLoop = file;
    } else {
      _pendingLoop = null;
      _resumeFailed = false;
      await _backend.playLooped(file);
    }
  }

  @override
  Future<void> stop() async {
    _changes++;
    _pendingLoop = null;
    _resumeFailed = false;
    await _backend.stop();
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
    await _backend.setVolume(_volume * _levelOf(_loopId));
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
    if (_paused || _resumeFailed) {
      _paused = false;
      _resumeFailed = false;
      final pending = _pendingLoop;
      _pendingLoop = null;
      final changes = _changes;
      try {
        if (pending == null) {
          await _backend.resume();
        } else {
          await _backend.playLooped(pending);
        }
      } on Object {
        // The loop is still pending, so the next resume tries again. A stop
        // or a new loop that came meanwhile wins: a muted music must stay
        // silent. The app is visible, so it is not paused any more.
        if (changes == _changes) {
          _resumeFailed = true;
          _pendingLoop = pending;
        }
        rethrow;
      }
    }
  }
}
