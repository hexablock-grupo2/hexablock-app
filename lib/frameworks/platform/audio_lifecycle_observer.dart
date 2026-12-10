import 'package:flutter/widgets.dart';

/// A sound player that can be held while the app is hidden.
abstract interface class PausableSound {
  /// Holds what is playing, and plays nothing new, until [resume].
  Future<void> pause();

  /// Lets go on what [pause] held. It never starts music that was muted or
  /// never started: the player's mute is not changed by [pause] or [resume].
  Future<void> resume();
}

/// Holds the sounds when the app is hidden and lets them go on when it is
/// shown again.
///
/// Call [start] once after the Flutter binding exists, and [dispose] when the
/// app is torn down.
final class AudioLifecycleObserver with WidgetsBindingObserver {
  AudioLifecycleObserver(this._sounds);

  final List<PausableSound> _sounds;

  Future<void> _queue = Future.value();

  /// Completes when every pause and resume asked so far has finished.
  @visibleForTesting
  Future<void> get idle => _queue;

  /// Starts to watch the app's lifecycle.
  void start() => WidgetsBinding.instance.addObserver(this);

  /// Stops watching.
  void dispose() => WidgetsBinding.instance.removeObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _enqueue((sound) => sound.pause());
      case AppLifecycleState.resumed:
        _enqueue((sound) => sound.resume());
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        // `inactive` is also a call or a dialog over the app: the music goes
        // on. `hidden` follows it when the app really leaves the screen.
        break;
    }
  }

  /// Runs the changes one after the other, so a quick hide and show never
  /// cross each other.
  void _enqueue(Future<void> Function(PausableSound sound) action) {
    _queue = _queue.then((_) async {
      for (final sound in _sounds) {
        try {
          await action(sound);
        } on Object {
          // A sound that cannot be held is not worth stopping the app for.
        }
      }
    });
  }
}
