import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/frameworks/platform/audio_backend.dart';
import 'package:hexablock_app/frameworks/platform/music_tracks.dart';
import 'package:hexablock_app/frameworks/platform/plugin_sound_player.dart';

/// Records what it is asked and plays nothing. It keeps the state a real
/// backend has for the loop: started, held by a pause, or stopped.
class _FakeBackend implements AudioBackend {
  final List<String> prepared = [];
  final List<String> played = [];
  final List<String> looped = [];
  final List<double> volumes = [];
  int stops = 0;
  int pauses = 0;
  int resumes = 0;
  Object? failure;

  /// While set, [playLooped] waits for it before it answers.
  Completer<void>? loopGate;
  bool _looping = false;
  bool _held = false;

  /// Whether the loop would be heard now.
  bool get sounding => _looping && !_held;

  @override
  Future<void> pause() async {
    _failIfBroken();
    pauses++;
    if (_looping) {
      _held = true;
    }
  }

  @override
  Future<void> resume() async {
    _failIfBroken();
    resumes++;
    _held = false;
  }

  @override
  Future<void> prepare(List<String> files) async => prepared.addAll(files);

  @override
  Future<void> playOnce(String file) async {
    _failIfBroken();
    played.add(file);
  }

  @override
  Future<void> playLooped(String file) async {
    await loopGate?.future;
    _failIfBroken();
    looped.add(file);
    _looping = true;
    _held = false;
  }

  @override
  Future<void> setVolume(double volume) async => volumes.add(volume);

  @override
  Future<void> stop() async {
    _failIfBroken();
    stops++;
    _looping = false;
    _held = false;
  }

  void _failIfBroken() {
    final error = failure;
    if (error != null) {
      throw error;
    }
  }
}

void main() {
  late _FakeBackend effects;
  late _FakeBackend music;
  late PluginSoundPlayer effectPlayer;
  late PluginSoundPlayer musicPlayer;

  setUp(() {
    effects = _FakeBackend();
    music = _FakeBackend();
    effectPlayer = PluginSoundPlayer.effects(effects);
    musicPlayer = PluginSoundPlayer.music(music);
  });

  group('PluginSoundPlayer effects', () {
    test('should_play_the_sfx_file_when_an_effect_id_is_played', () async {
      // Arrange

      // Act
      await effectPlayer.play('fit-place');

      // Assert
      expect(effects.played, ['assets/audio/sfx/fit-place.wav']);
    });

    test('should_load_the_sfx_files_when_effects_are_prepared', () async {
      // Arrange

      // Act
      await effectPlayer.prepare({'pick', 'fit-place'});

      // Assert
      expect(effects.prepared, [
        'assets/audio/sfx/pick.wav',
        'assets/audio/sfx/fit-place.wav',
      ]);
      expect(effects.played, isEmpty);
    });

    test('should_stop_the_backend_when_stopped', () async {
      // Arrange

      // Act
      await effectPlayer.stop();

      // Assert
      expect(effects.stops, 1);
    });

    // The failure comes as a failed future, never as a throw from the call.
    test(
      'should_fail_without_playing_when_the_id_is_not_a_sound_name',
      () async {
        // Arrange
        const wrong = ['', 'Place', '../music/loop', 'a b', 'place.wav', '-x'];

        // Act
        final attempts = wrong.map(effectPlayer.play).toList();

        // Assert
        for (final attempt in attempts) {
          await expectLater(attempt, throwsArgumentError);
        }
        expect(effects.played, isEmpty);
      },
    );
  });

  group('PluginSoundPlayer music', () {
    test('should_loop_the_track_file_when_a_track_id_is_looped', () async {
      // Arrange

      // Act
      await musicPlayer.loop('piano');

      // Assert
      expect(music.looped, ['assets/audio/music/piano.ogg']);
    });

    // should_play_the_first_track_when_the_id_is_unknown
    test('should_play_the_first_track_when_the_id_is_unknown', () async {
      // Arrange

      // Act
      await musicPlayer.loop('place');

      // Assert
      expect(music.looped, ['assets/audio/music/guitar.ogg']);
    });

    // The settings only know the name of the default track.
    test('should_be_the_first_track_when_it_is_the_default_setting', () {
      // Arrange
      const id = UserSettings.defaultMusicTrack;

      // Act
      final first = MusicTracks.all.first.id;

      // Assert
      expect(first, id);
    });

    test('should_play_at_the_bar_times_the_music_level_when_looped', () async {
      // Arrange
      await musicPlayer.setVolume(0.7);

      // Act
      await musicPlayer.loop('guitar');

      // Assert
      expect(music.volumes.last, closeTo(0.7 * 0.6, 1e-9));
    });

    test(
      'should_follow_the_bar_when_the_volume_changes_while_playing',
      () async {
        // Arrange
        await musicPlayer.loop('guitar');

        // Act
        await musicPlayer.setVolume(0.3);

        // Assert
        expect(music.volumes.last, closeTo(0.3 * 0.6, 1e-9));
      },
    );

    test('should_pass_the_bar_as_it_is_when_it_is_an_effect_volume', () async {
      // Arrange

      // Act
      await effectPlayer.setVolume(0.3);

      // Assert
      expect(effects.volumes, [0.3]);
    });
  });

  group('PluginSoundPlayer with the audio facade', () {
    late AudioFacade audio;

    setUp(() {
      audio = AudioFacade(music: musicPlayer, effects: effectPlayer);
    });

    test('should_stop_the_music_when_it_is_muted', () async {
      // Arrange
      await audio.startMusic();

      // Act
      await audio.setMusicMuted(true);

      // Assert
      expect(music.looped, hasLength(1));
      expect(music.stops, 1);
    });

    test('should_loop_the_music_again_when_it_is_unmuted', () async {
      // Arrange
      await audio.startMusic();
      await audio.setMusicMuted(true);

      // Act
      await audio.setMusicMuted(false);

      // Assert
      expect(music.looped, hasLength(2));
    });

    test('should_play_no_effect_when_effects_are_muted', () async {
      // Arrange
      await audio.setSoundMuted(true);

      // Act
      await audio.playEffect('place');

      // Assert
      expect(effects.played, isEmpty);
      expect(effects.stops, 1);
    });

    test('should_play_the_effect_when_effects_are_not_muted', () async {
      // Arrange

      // Act
      await audio.playEffect('clear');

      // Assert
      expect(effects.played, ['assets/audio/sfx/clear.wav']);
    });

    test('should_not_throw_when_the_device_cannot_play', () async {
      // Arrange
      effects.failure = StateError('no audio device');
      music.failure = StateError('no audio device');

      // Act
      Future<void> act() async {
        await audio.startMusic();
        await audio.playEffect('place');
        await audio.setMusicMuted(true);
      }

      // Assert
      await expectLater(act(), completes);
    });
  });

  group('PluginSoundPlayer while the app is hidden', () {
    late AudioFacade audio;

    setUp(() {
      audio = AudioFacade(music: musicPlayer, effects: effectPlayer);
    });

    Future<void> hide() async {
      await musicPlayer.pause();
      await effectPlayer.pause();
    }

    Future<void> show() async {
      await musicPlayer.resume();
      await effectPlayer.resume();
    }

    test('should_hold_the_music_when_the_app_is_hidden', () async {
      // Arrange
      await audio.startMusic();

      // Act
      await hide();

      // Assert
      expect(music.sounding, isFalse);
    });

    test('should_play_the_music_again_when_the_app_is_shown', () async {
      // Arrange
      await audio.startMusic();
      await hide();

      // Act
      await show();

      // Assert
      expect(music.sounding, isTrue);
      expect(music.looped, hasLength(1));
    });

    test('should_stay_silent_when_the_music_never_started', () async {
      // Arrange
      await hide();

      // Act
      await show();

      // Assert
      expect(music.sounding, isFalse);
      expect(music.looped, isEmpty);
    });

    // should_stay_silent_when_a_track_or_volume_is_set_before_or_while_hidden
    test('should_stay_silent_when_a_track_or_volume_is_set_before_the_music_starts', () async {
      // Arrange
      await audio.chooseMusic('piano');
      await audio.setMusicVolume(30);
      await audio.chooseMusic('uke');

      // Act
      final silentBefore = music.looped.isEmpty && !music.sounding;
      await audio.startMusic();

      // Assert
      expect(silentBefore, isTrue);
      expect(music.looped, ['assets/audio/music/uke.ogg']);
      expect(music.volumes.last, closeTo(0.3 * 0.6, 1e-9));
    });

    test(
      'should_stay_silent_when_a_track_or_volume_is_set_while_hidden',
      () async {
        // Arrange
        await audio.startMusic();
        await hide();

        // Act
        await audio.chooseMusic('piano');
        await audio.setMusicVolume(30);
        await audio.chooseMusic('uke');
        final silentWhileHidden = !music.sounding && music.looped.length == 1;
        await show();

        // Assert
        expect(silentWhileHidden, isTrue);
        expect(music.sounding, isTrue);
        expect(music.looped, [
          'assets/audio/music/guitar.ogg',
          'assets/audio/music/uke.ogg',
        ]);
        expect(music.volumes.last, closeTo(0.3 * 0.6, 1e-9));
      },
    );

    test('should_stay_silent_when_the_music_was_muted_before_hiding', () async {
      // Arrange
      await audio.startMusic();
      await audio.setMusicMuted(true);
      await hide();

      // Act
      await show();

      // Assert
      expect(music.sounding, isFalse);
    });

    test('should_stay_silent_when_the_music_is_muted_while_hidden', () async {
      // Arrange
      await audio.startMusic();
      await hide();
      await audio.setMusicMuted(true);

      // Act
      await show();

      // Assert
      expect(music.sounding, isFalse);
    });

    test('should_play_when_the_music_is_unmuted_while_hidden', () async {
      // Arrange
      await audio.startMusic();
      await audio.setMusicMuted(true);
      await hide();
      await audio.setMusicMuted(false);
      expect(music.sounding, isFalse);

      // Act
      await show();

      // Assert
      expect(music.sounding, isTrue);
    });

    test(
      'should_not_change_the_mute_when_the_app_is_hidden_and_shown',
      () async {
        // Arrange
        await audio.startMusic();
        await audio.setMusicMuted(true);

        // Act
        await hide();
        await show();
        await audio.setMusicMuted(false);

        // Assert
        expect(music.sounding, isTrue);
      },
    );

    test('should_play_no_effect_when_one_is_asked_while_hidden', () async {
      // Arrange
      await hide();

      // Act
      await audio.playEffect('place');

      // Assert
      expect(effects.played, isEmpty);
    });

    test('should_play_effects_again_when_the_app_is_shown', () async {
      // Arrange
      await hide();
      await show();

      // Act
      await audio.playEffect('place');

      // Assert
      expect(effects.played, ['assets/audio/sfx/place.wav']);
    });

    test(
      'should_play_the_music_when_resumed_again_after_a_failed_loop',
      () async {
        // Arrange
        await hide();
        await audio.startMusic();
        music.failure = StateError('no audio device');
        await expectLater(musicPlayer.resume(), throwsStateError);
        music.failure = null;

        // Act
        await musicPlayer.resume();

        // Assert
        expect(music.sounding, isTrue);
        expect(music.looped, ['assets/audio/music/guitar.ogg']);
      },
    );

    test(
      'should_resume_the_backend_again_when_the_first_resume_failed',
      () async {
        // Arrange
        await audio.startMusic();
        await hide();
        music.failure = StateError('no audio device');
        await expectLater(musicPlayer.resume(), throwsStateError);
        music.failure = null;

        // Act
        await musicPlayer.resume();

        // Assert
        expect(music.sounding, isTrue);
      },
    );

    test(
      'should_stay_silent_when_the_music_is_muted_after_a_failed_resume',
      () async {
        // Arrange
        await hide();
        await audio.startMusic();
        music.failure = StateError('no audio device');
        await expectLater(musicPlayer.resume(), throwsStateError);
        music.failure = null;
        await audio.setMusicMuted(true);

        // Act
        await musicPlayer.resume();

        // Assert
        expect(music.sounding, isFalse);
        expect(music.looped, isEmpty);
      },
    );

    test(
      'should_stay_silent_when_the_music_is_muted_while_the_resume_fails',
      () async {
        // Arrange
        await hide();
        await audio.startMusic();
        music.loopGate = Completer<void>();
        final resuming = musicPlayer.resume();
        await audio.setMusicMuted(true);
        music.failure = StateError('no audio device');
        music.loopGate!.complete();
        await expectLater(resuming, throwsStateError);
        music.failure = null;

        // Act
        await musicPlayer.resume();

        // Assert
        expect(music.sounding, isFalse);
        expect(music.looped, isEmpty);
      },
    );

    group('after a resume that failed', () {
      setUp(() async {
        await audio.startMusic();
        await hide();
        music.failure = StateError('no audio device');
        await expectLater(musicPlayer.resume(), throwsStateError);
        music.failure = null;
      });

      test('should_play_the_track_when_one_is_chosen', () async {
        // Arrange

        // Act
        await audio.chooseMusic('piano');

        // Assert
        expect(music.sounding, isTrue);
        expect(music.looped.last, 'assets/audio/music/piano.ogg');
      });

      test('should_play_the_music_when_muted_and_unmuted', () async {
        // Arrange
        await audio.setMusicMuted(true);

        // Act
        await audio.setMusicMuted(false);

        // Assert
        expect(music.sounding, isTrue);
      });

      test('should_not_start_it_twice_when_resumed_after_a_choice', () async {
        // Arrange
        await audio.chooseMusic('piano');

        // Act
        await musicPlayer.resume();

        // Assert
        expect(music.looped, hasLength(2));
      });

      test('should_hold_the_music_when_hidden_after_a_choice', () async {
        // Arrange
        await audio.chooseMusic('piano');

        // Act
        await hide();

        // Assert
        expect(music.sounding, isFalse);
      });
    });

    test('should_ask_the_backend_once_when_paused_twice', () async {
      // Arrange
      await musicPlayer.pause();

      // Act
      await musicPlayer.pause();

      // Assert
      expect(music.pauses, 1);
    });

    test('should_do_nothing_when_resumed_without_a_pause', () async {
      // Arrange

      // Act
      await musicPlayer.resume();

      // Assert
      expect(music.resumes, 0);
    });
  });
}
