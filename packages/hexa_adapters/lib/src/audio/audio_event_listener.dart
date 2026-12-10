import 'dart:async';

import 'package:hexa_engine/hexa_engine.dart';

import 'audio_facade.dart';

/// Plays the sound of each game event (Observer), looked up by
/// `GameEvent.name()` in a table.
///
/// A new variant or a new sound is a new row in the table: the listener never
/// asks which variant is playing. An event with no row is silent.
final class AudioEventListener implements IGameEventListener {
  AudioEventListener(this._audio, [this._sounds = defaultSounds]);

  /// Event name to sound id, for the events of the four variants and the
  /// shared ones.
  static const Map<String, String> defaultSounds = {
    'piece-placed': 'place',
    'line-cleared': 'clear',
    'tile-merged': 'merge',
    'tile-spawned': 'spawn',
    'stack-merged': 'stack-merge',
    'stack-completed': 'complete',
    'fit-piece-placed': 'fit-place',
    'fit-piece-removed': 'fit-remove',
    'move-rejected': 'rejected',
    'game-over': 'game-over',
  };

  final AudioFacade _audio;
  final Map<String, String> _sounds;

  /// A sound that fails to play never stops the game, so its error is dropped.
  @override
  void onEvent(GameEvent event) {
    final sound = _sounds[event.name()];
    if (sound != null) {
      unawaited(_audio.playEffect(sound).onError((_, _) {}));
    }
  }
}
