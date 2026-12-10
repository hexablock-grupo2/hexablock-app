import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'audio_backend.dart';

/// Plays through the `audioplayers` plugin.
///
/// Use one instance for the effects and another for the music: each has its
/// own volume and its own audio focus.
final class AudioplayersBackend implements AudioBackend {
  /// [volume] goes from 0 to 1. With [mixWithOthers] the sound does not take
  /// the audio focus, so an effect never pauses the music or another app.
  AudioplayersBackend({
    this.volume = 1.0,
    bool mixWithOthers = false,
    this.maxOverlap = 4,
  }) : _context = AudioContextConfig(
         focus: mixWithOthers
             ? AudioContextConfigFocus.mixWithOthers
             : AudioContextConfigFocus.gain,
       ).build();

  final double volume;

  /// How many copies of one effect are kept ready to overlap.
  final int maxOverlap;

  /// Finds the files of the app bundle. Files are given as in `pubspec.yaml`
  /// (`assets/...`), so it adds no prefix: the plugin's default prefix is
  /// `assets/`, which would look for `assets/assets/...`.
  @visibleForTesting
  final AudioCache cache = AudioCache(prefix: '');

  final AudioContext _context;
  final Map<String, Future<AudioPool>> _pools = {};
  AudioPlayer? _looping;

  @override
  Future<void> playOnce(String file) async {
    final pool = await _poolOf(file);
    await pool.start(volume: volume);
  }

  @override
  Future<void> playLooped(String file) async {
    final player = _looping ??= AudioPlayer()..audioCache = cache;
    await player.setReleaseMode(ReleaseMode.loop);
    await player.play(AssetSource(file), volume: volume, ctx: _context);
  }

  @override
  Future<void> stop() async {
    await _looping?.stop();
    final pools = _pools.values.toList();
    _pools.clear();
    for (final pool in pools) {
      try {
        await (await pool).dispose();
      } on Object {
        // A pool that never started has nothing to stop.
      }
    }
  }

  /// One pool per file keeps its players loaded, so an effect starts without
  /// delay, and creates more players when the same effect overlaps itself.
  Future<AudioPool> _poolOf(String file) async {
    final pool = _pools.putIfAbsent(
      file,
      () => AudioPool.create(
        source: AssetSource(file),
        maxPlayers: maxOverlap,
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
}
