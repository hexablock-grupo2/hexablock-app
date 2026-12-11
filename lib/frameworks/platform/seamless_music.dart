import 'dart:async';
import 'dart:math';

import 'package:hexa_common/hexa_common.dart';

import 'audio_backend.dart';

/// Plays the music without a gap. Every loop has a player of its own: when a
/// track is about to repeat, or the track changes, the next loop starts on a
/// new player and for a moment both are heard, one fading out and the other
/// fading in.
///
/// Each player repeats its track by itself, and the one that is heard is kept
/// until the next one really plays. So if the next one fails, is slow, or is
/// thrown away because something else was asked meanwhile, the music goes on
/// as a plain loop.
///
/// Only a player that starts in silence takes the audio focus of the phone.
/// Android pauses the player that loses the focus, so a new one that took it
/// would cut the one that fades out.
final class SeamlessMusic implements AudioBackend {
  SeamlessMusic(this._newPlayer);

  /// How long both loops are heard when a track repeats.
  static const Duration repeatOverlap = Duration(seconds: 4);

  /// How long both loops are heard when the track changes.
  static const Duration changeOverlap = Duration(milliseconds: 500);

  /// A shorter track repeats without an overlap.
  static const Duration shortestTrack = Duration(seconds: 20);

  /// How often the volumes move during an overlap.
  static const Duration _step = Duration(milliseconds: 50);

  final LoopBackend Function({
    required double volume,
    required bool mixWithOthers,
  })
  _newPlayer;

  /// The player of the next loop, until it really plays.
  LoopBackend? _loading;

  /// The player of the music, once it plays and until it is stopped.
  LoopBackend? _player;

  /// The player that fades out. There is one only during an overlap.
  LoopBackend? _leaving;

  /// The track that was asked for and the one that [_player] plays. They
  /// differ while a track loads and after it could not be played.
  String _wanted = '';
  String _playing = '';

  double _volume = 1.0;

  /// The part of the volume, from 0 to 1, that [_player] has. The rest is for
  /// [_leaving].
  double _share = 1.0;

  /// [pause] is holding the music.
  bool _held = false;

  /// The only timer: it waits for the repeat or it moves the overlap.
  Timer? _timer;

  /// Grows with everything that is asked. Whoever was waiting for the device
  /// and sees that it changed must not go on.
  int _changes = 0;

  @override
  Future<void> playLooped(String file) async {
    unawaited(_held ? stop() : _keepOnePlayer());
    _wanted = file;
    await _start(changeOverlap);
  }

  @override
  Future<void> stop() async {
    final player = _player;
    _player = null;
    _wanted = '';
    _playing = '';
    _held = false;
    await Future.wait([
      _keepOnePlayer(),
      if (player != null) _quietly(player.dispose),
    ]);
  }

  @override
  Future<void> pause() async {
    _held = true;
    await Future.wait([
      _keepOnePlayer(),
      if (_player case final player?) player.pause(),
    ]);
  }

  /// A track that was loading when [pause] came starts again.
  @override
  Future<void> resume() async {
    if (!_held) {
      return;
    }
    final changes = ++_changes;
    await _player?.resume();
    if (changes != _changes) {
      return;
    }
    // Cleared only now, so a failed resume is retried.
    _held = false;
    if (_wanted == _playing) {
      await _waitForRepeat();
      return;
    }
    try {
      await _start(changeOverlap);
    } on Object {
      // Music that plays is enough. If there is none, resume is retried.
      if (_player == null) {
        _held = true;
        rethrow;
      }
    }
  }

  @override
  Future<void> setVolume(double volume) {
    _volume = volume;
    return _applyVolume();
  }

  /// Music has no effects of its own: they go to the player that is on.
  @override
  Future<void> prepare(List<String> files) async => _player?.prepare(files);

  @override
  Future<void> playOnce(String file) async => _player?.playOnce(file);

  /// Starts the wanted track on a new player. Music that plays goes on until
  /// the new player plays too, and then fades out over [overlap].
  Future<void> _start(Duration overlap) async {
    final changes = _changes;
    final old = _player;
    final next = _newPlayer(
      volume: old == null ? _volume : 0.0,
      mixWithOthers: old != null,
    );
    _loading = next;
    try {
      await next.playLooped(_wanted);
    } on Object {
      if (changes == _changes) {
        unawaited(_keepOnePlayer());
        rethrow;
      }
      // It was thrown away meanwhile: that it failed means nothing.
    }
    if (changes != _changes) {
      return;
    }
    _loading = null;
    _player = next;
    _playing = _wanted;
    if (old == null) {
      // The volume may have changed while it loaded.
      unawaited(_applyVolume());
      await _waitForRepeat();
    } else {
      _leaving = old;
      _share = 0.0;
      _overlap(overlap);
    }
  }

  /// Moves the volume from the old player to the new one, little by little.
  void _overlap(Duration time) {
    final steps = max(1, time.inMilliseconds ~/ _step.inMilliseconds);
    _timer = Timer.periodic(_step, (timer) {
      if (timer.tick < steps) {
        _share = timer.tick / steps;
        unawaited(_applyVolume());
      } else {
        unawaited(_keepOnePlayer());
        unawaited(_waitForRepeat());
      }
    });
  }

  /// Keeps only the player of the music, at full volume, and no timer: the
  /// one that loads and the one that fades out are thrown away. All but the
  /// answer of the device happens at once.
  Future<void> _keepOnePlayer() async {
    _changes++;
    _timer?.cancel();
    final others = [?_loading, ?_leaving];
    _loading = null;
    _leaving = null;
    _share = 1.0;
    if (others.isNotEmpty) {
      await Future.wait([
        for (final other in others) _quietly(other.dispose),
        _applyVolume(),
      ]);
    }
  }

  /// Starts the overlap when the track is about to repeat. When the time
  /// comes it asks the device again, because the phone may have held the
  /// music meanwhile, for a call. A device that does not know how long the
  /// track is just repeats it.
  Future<void> _waitForRepeat() async {
    final changes = _changes;
    final progress = await _progress();
    if (changes != _changes) {
      return;
    }
    if (progress case Present(value: LoopProgress(:final length, :final left))
        when length >= shortestTrack) {
      final wait = left - repeatOverlap;
      if (wait > _step) {
        _timer = Timer(wait, () => unawaited(_waitForRepeat()));
      } else {
        await _quietly(() => _start(left));
      }
    }
  }

  Future<Optional<LoopProgress>> _progress() async {
    try {
      return await _player?.progress() ?? const Optional.empty();
    } on Object {
      return const Optional.empty();
    }
  }

  Future<void> _applyVolume() => Future.wait([
    if (_player case final player?)
      _quietly(() => player.setVolume(_volume * _share)),
    if (_leaving case final leaving?)
      _quietly(() => leaving.setVolume(_volume * (1 - _share))),
  ]);

  /// A volume or an overlap that fails is not worth stopping the music for.
  Future<void> _quietly(Future<void> Function() call) async {
    try {
      await call();
    } on Object {
      // See above.
    }
  }
}
