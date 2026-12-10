import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';

import '../platform/audio_backend.dart';
import '../platform/audio_lifecycle_observer.dart';
import '../platform/plugin_sound_player.dart';

/// The music and the sound effects of the app.
final class AppAudio {
  AppAudio({required AudioBackend music, required AudioBackend effects})
    : _music = PluginSoundPlayer.music(music),
      _effects = PluginSoundPlayer.effects(effects);

  final PluginSoundPlayer _music;
  final PluginSoundPlayer _effects;

  late final AudioFacade facade = AudioFacade(music: _music, effects: _effects);

  late final AudioLifecycleObserver _lifecycle = AudioLifecycleObserver([
    _music,
    _effects,
  ]);

  /// Applies the saved mutes before anything can sound.
  Future<void> start({
    required bool soundMuted,
    required bool musicMuted,
  }) async {
    _lifecycle.start();
    await facade.setSoundMuted(soundMuted);
    await facade.setMusicMuted(musicMuted);
  }

  /// Starts the music, unless it already started. Nobody waits for it: a slow
  /// device must not hold the app.
  void startMusic() => unawaited(facade.startMusic());

  /// Silences everything.
  void dispose() {
    _lifecycle.dispose();
    unawaited(facade.setSoundMuted(true));
    unawaited(facade.setMusicMuted(true));
  }
}
