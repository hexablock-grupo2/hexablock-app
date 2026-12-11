import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';

import '../platform/audio_backend.dart';
import '../platform/audio_lifecycle_observer.dart';
import '../platform/plugin_sound_player.dart';
import '../presentation/game/end_moment.dart';
import '../presentation/game/game_screen.dart';
import '../presentation/widgets/alert_layer.dart';

/// The music and the sound effects of the app.
final class AppAudio {
  AppAudio({required AudioBackend music, required AudioBackend effects})
    : _music = PluginSoundPlayer.music(music),
      _effects = PluginSoundPlayer.effects(effects);

  /// The effects that any game may play, whatever its own sounds are.
  static const Set<String> sharedEffects = {
    GameScreen.pickedSound,
    GameScreen.refusedSound,
    AlertLayer.warningSound,
    EndMoment.winSound,
    EndMoment.loseSound,
  };

  final PluginSoundPlayer _music;
  final PluginSoundPlayer _effects;

  late final AudioFacade facade = AudioFacade(music: _music, effects: _effects);

  late final AudioLifecycleObserver _lifecycle = AudioLifecycleObserver([
    _music,
    _effects,
  ]);

  /// Applies the saved mutes, volumes and music track before anything can
  /// sound.
  Future<void> start({
    required bool soundMuted,
    required bool musicMuted,
    required int soundVolume,
    required int musicVolume,
    required String musicTrack,
  }) async {
    _lifecycle.start();
    await facade.setSoundVolume(soundVolume);
    await facade.setMusicVolume(musicVolume);
    await facade.chooseMusic(musicTrack);
    await facade.setSoundMuted(soundMuted);
    await facade.setMusicMuted(musicMuted);
  }

  /// Loads the effects of a game that opens: its own [sounds] and the shared
  /// ones. Nobody waits for it.
  void prepareGame(Set<String> sounds) =>
      unawaited(facade.prepareEffects({...sounds, ...sharedEffects}));

  /// Plays a sound effect. Nobody waits for it.
  void playEffect(String sound) => unawaited(facade.playEffect(sound));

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
