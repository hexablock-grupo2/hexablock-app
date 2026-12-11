import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:hexa_common/hexa_common.dart';

import 'audio_backend.dart';

/// Plays through the `audioplayers` plugin.
///
/// Use one instance for the effects and others for the music: each has its
/// own volume and its own audio focus.
final class AudioplayersBackend implements LoopBackend {
  /// [volume] goes from 0 to 1 and is the volume until [setVolume] changes
  /// it. With [mixWithOthers] the sound does not take the audio focus, so an
  /// effect never pauses the music or another app.
  AudioplayersBackend({
    this._volume = 1.0,
    bool mixWithOthers = false,
    this.readyPlayers = 2,
    this.keptPlayers = 4,
  }) : _context = AudioContextConfig(
         focus: mixWithOthers
             ? AudioContextConfigFocus.mixWithOthers
             : AudioContextConfigFocus.gain,
       ).build();

  /// The volume of the loop and of the next effects, from 0 to 1.
  double get volume => _volume;

  double _volume;

  /// How many players of one effect are loaded before the effect is first
  /// played, so two copies of it can start at once without waiting.
  final int readyPlayers;

  /// How many players of one effect are kept for the next time. When more
  /// copies overlap, the extra players are created for the occasion and
  /// released when they end.
  final int keptPlayers;

  /// Finds the files of the app bundle. Files are given as in `pubspec.yaml`
  /// (`assets/...`), so it adds no prefix: the plugin's default prefix is
  /// `assets/`, which would look for `assets/assets/...`.
  ///
  /// The plugin copies each file to a folder of the device named after the id.
  /// The id is fixed, because the plugin's own is new every time the app is
  /// opened and would leave one more copy behind.
  ///
  /// All the backends share it, so a file is copied once: a second copy would
  /// be written over the file that another player is playing.
  @visibleForTesting
  static final AudioCache cache = AudioCache(prefix: '', cacheId: 'hexablock');

  final AudioContext _context;
  final Map<String, Future<AudioPool>> _pools = {};
  AudioPlayer? _looping;

  /// Grows at every [stop]. A call that was waiting for the plugin when
  /// [stop] arrived sees that it changed and must not sound.
  int _generation = 0;

  /// The files of the last [prepare], unless [stop] came after it.
  List<String> _preparing = const [];

  /// A loop was started and [stop] has not come since.
  bool _loopRequested = false;

  /// [pause] is holding the loop.
  bool _suspended = false;

  /// One file after the other, so that opening a game does not stutter.
  @override
  Future<void> prepare(List<String> files) async {
    _preparing = files;
    final others = _pools.keys.where((file) => !files.contains(file)).toList();
    for (final file in others) {
      if (_pools.remove(file) case final pool?) {
        unawaited(_disposeQuietly(pool));
      }
    }
    for (final file in files) {
      if (!identical(_preparing, files)) {
        // stop() or another prepare() arrived while a file was loading.
        return;
      }
      try {
        await _poolOf(file);
      } on Object {
        // playOnce() tries again.
      }
    }
  }

  @override
  Future<void> playOnce(String file) async {
    final generation = _generation;
    final pool = await _poolOf(file);
    if (generation != _generation) {
      // stop() arrived while the pool was loading and has disposed it.
      return;
    }
    final halt = await pool.start(volume: _volume);
    if (generation != _generation) {
      // stop() arrived while the player was starting: it may have missed it.
      await halt();
      await pool.dispose();
    }
  }

  @override
  Future<void> playLooped(String file) async {
    final generation = _generation;
    _loopRequested = true;
    _suspended = false;
    final player = _looping ??= _createLoopingPlayer();
    await player.setReleaseMode(ReleaseMode.loop);
    if (generation != _generation) {
      return;
    }
    await player.play(AssetSource(file), volume: _volume, ctx: _context);
    if (generation != _generation) {
      await player.stop();
    } else if (_suspended) {
      // pause() arrived while the loop was preparing, and play() overrode it.
      await player.pause();
    }
  }

  @override
  Future<void> pause() async {
    if (_loopRequested && !_suspended) {
      _suspended = true;
      await _looping?.pause();
    }
  }

  @override
  Future<void> resume() async {
    if (_suspended) {
      // Cleared only after the plugin answered, so a failed resume is retried.
      await _looping?.resume();
      _suspended = false;
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
    await _looping?.setVolume(volume);
  }

  @override
  Future<Optional<LoopProgress>> progress() async {
    final length = await _looping?.getDuration();
    final position = await _looping?.getCurrentPosition();
    return length == null || position == null
        ? const Optional.empty()
        : Optional.of(LoopProgress(length: length, position: position));
  }

  @override
  Future<void> stop() => _silence((loop) => loop.stop());

  @override
  Future<void> dispose() => _silence((loop) => loop.dispose());

  /// Ends everything, the loop by means of [endLoop].
  Future<void> _silence(Future<void> Function(AudioPlayer loop) endLoop) async {
    _generation++;
    _preparing = const [];
    _loopRequested = false;
    _suspended = false;
    final pools = _pools.values.toList();
    _pools.clear();
    try {
      if (_looping case final loop?) {
        await endLoop(loop);
      }
    } finally {
      for (final pool in pools) {
        await _disposeQuietly(pool);
      }
    }
  }

  /// Without a position updater: the plugin's asks for a new frame, and for
  /// the position, on every frame while the player plays. Music never ends, so
  /// the app would draw all the time. [progress] asks for it when needed.
  AudioPlayer _createLoopingPlayer() => AudioPlayer()
    ..audioCache = cache
    ..positionUpdater = null;

  /// One pool per file keeps its players loaded, so an effect starts without
  /// delay, and creates more players when the same effect overlaps itself.
  Future<AudioPool> _poolOf(String file) async {
    final pool = _pools.putIfAbsent(
      file,
      () => AudioPool.create(
        source: AssetSource(file),
        minPlayers: readyPlayers,
        maxPlayers: keptPlayers,
        audioCache: cache,
        audioContext: _context,
      ),
    );
    try {
      return await pool;
    } on Object {
      // Forget a pool that failed, so the next call tries again.
      if (identical(_pools[file], pool)) {
        _pools.remove(file);
      }
      rethrow;
    }
  }

  /// Disposes a pool and swallows what goes wrong. If the pool could not be
  /// created, whoever asked for it already got that error and there is
  /// nothing to dispose. If disposing fails, [stop] still has to finish: a
  /// mute must not be left half done.
  Future<void> _disposeQuietly(Future<AudioPool> pool) async {
    try {
      await (await pool).dispose();
    } on Object {
      // See above.
    }
  }
}
