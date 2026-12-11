import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/platform/audio_backend.dart';
import 'package:hexablock_app/frameworks/platform/audioplayers_backend.dart';
import 'package:hexablock_app/frameworks/platform/plugin_sound_player.dart';

import '../../support/fake_audio_platform.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final effect = PluginSoundPlayer.effectFileOf('place');
  final music = PluginSoundPlayer.musicFileOf('guitar');

  late FakeAudioPlatform platform;

  setUp(() {
    platform = FakeAudioPlatform(binding)..install();
  });

  tearDown(() => platform.uninstall());

  group('AudioplayersBackend files', () {
    test('should_load_the_bundled_file_when_given_its_pubspec_path', () async {
      // Arrange

      // Act
      final uri = await AudioplayersBackend.cache.load(effect);

      // Assert
      final header = File.fromUri(uri).readAsBytesSync().sublist(0, 4);
      expect(String.fromCharCodes(header), 'RIFF');
    });

    test('should_write_the_same_file_when_the_app_is_opened_again', () async {
      // Arrange
      final before = await AudioplayersBackend.cache.load(music);
      AudioplayersBackend.cache.loadedFiles.clear();

      // Act
      final after = await AudioplayersBackend.cache.load(music);

      // Assert
      expect(after, before);
    });

    test(
      'should_not_write_the_file_again_when_another_backend_plays_it',
      () async {
        // Arrange
        await AudioplayersBackend().playLooped(music);
        final file = File.fromUri(await AudioplayersBackend.cache.load(music));
        file.writeAsStringSync('it is being played');

        // Act
        await AudioplayersBackend().playLooped(music);

        // Assert
        expect(file.readAsStringSync(), 'it is being played');
      },
    );

    test('should_load_the_music_track_when_given_its_pubspec_path', () async {
      // Arrange

      // Act
      final uri = await AudioplayersBackend.cache.load(music);

      // Assert
      final header = File.fromUri(uri).readAsBytesSync().sublist(0, 4);
      expect(String.fromCharCodes(header), 'OggS');
    });
  });

  group('AudioplayersBackend music', () {
    test('should_send_the_loop_release_mode_when_the_music_loops', () async {
      // Arrange
      final backend = AudioplayersBackend();

      // Act
      await backend.playLooped(music);

      // Assert
      final modes = platform.callsOf('setReleaseMode');
      expect(modes, hasLength(1));
      expect(modes.single.arguments['releaseMode'], 'ReleaseMode.loop');
      expect(platform.callsOf('resume'), hasLength(1));
    });

    test('should_play_the_bundled_music_file_when_the_music_loops', () async {
      // Arrange
      final backend = AudioplayersBackend();

      // Act
      await backend.playLooped(music);

      // Assert
      final source = platform.callsOf('setSourceUrl').single;
      expect(source.arguments['isLocal'], isTrue);
      expect(
        source.arguments['url'],
        endsWith('assets/audio/music/guitar.ogg'),
      );
    });

    test('should_use_the_given_volume_when_the_music_loops', () async {
      // Arrange
      final backend = AudioplayersBackend(volume: 0.4);

      // Act
      await backend.playLooped(music);

      // Assert
      expect(platform.callsOf('setVolume').single.arguments['volume'], 0.4);
    });

    test('should_change_the_loop_volume_when_the_volume_is_set', () async {
      // Arrange
      final backend = AudioplayersBackend(volume: 0.4);
      await backend.playLooped(music);

      // Act
      await backend.setVolume(0.2);

      // Assert
      expect(platform.callsOf('setVolume').last.arguments['volume'], 0.2);
    });

    test(
      'should_play_the_next_loop_at_the_new_volume_when_it_was_set',
      () async {
        // Arrange
        final backend = AudioplayersBackend(volume: 0.4);
        await backend.setVolume(0.1);

        // Act
        await backend.playLooped(music);

        // Assert
        expect(platform.callsOf('setVolume').single.arguments['volume'], 0.1);
      },
    );

    test('should_take_the_audio_focus_when_the_music_loops', () async {
      // Arrange
      final backend = AudioplayersBackend();

      // Act
      await backend.playLooped(music);

      // Assert
      final context = platform.callsOf('setAudioContext').single;
      expect(context.arguments['audioFocus'], AndroidAudioFocus.gain.value);
    });

    test('should_ask_for_no_frames_when_the_music_loops', () async {
      // Arrange
      final before = binding.transientCallbackCount;
      final backend = AudioplayersBackend();

      // Act
      await backend.playLooped(music);

      // Assert
      expect(binding.transientCallbackCount, before);
      expect(platform.callsOf('getCurrentPosition'), isEmpty);
    });

    test('should_ask_for_no_frames_when_the_music_is_resumed', () async {
      // Arrange
      final before = binding.transientCallbackCount;
      final backend = AudioplayersBackend();
      await backend.playLooped(music);
      await backend.pause();

      // Act
      await backend.resume();

      // Assert
      expect(binding.transientCallbackCount, before);
    });

    test('should_stop_the_music_when_stopped', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playLooped(music);
      final player = platform.playerIds.single;

      // Act
      await backend.stop();

      // Assert
      expect(platform.callsOf('stop', playerId: player), hasLength(1));
    });

    test('should_loop_again_when_the_music_starts_after_a_stop', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playLooped(music);
      await backend.stop();

      // Act
      await backend.playLooped(music);

      // Assert
      expect(platform.callsOf('resume'), hasLength(2));
      expect(platform.playerIds, hasLength(1));
    });

    test(
      'should_not_sound_when_stop_arrives_while_the_music_prepares',
      () async {
        // Arrange
        final backend = AudioplayersBackend();
        final release = platform.hold('setReleaseMode');
        final playing = backend.playLooped(music);
        await platform.untilCalled('setReleaseMode');

        // Act
        await backend.stop();
        release();
        await playing;

        // Assert
        expect(platform.callsOf('resume'), isEmpty);
      },
    );
  });

  group('AudioplayersBackend progress and dispose', () {
    test('should_tell_how_far_the_loop_is_when_the_device_knows', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playLooped(music);
      platform
        ..length = const Duration(seconds: 85)
        ..position = const Duration(seconds: 60);

      // Act
      final progress = await backend.progress();

      // Assert
      expect(progress, isA<Present<LoopProgress>>());
      final value = (progress as Present<LoopProgress>).value;
      expect(value.length, const Duration(seconds: 85));
      expect(value.left, const Duration(seconds: 25));
    });

    test('should_tell_nothing_when_the_device_does_not_know', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playLooped(music);

      // Act
      final progress = await backend.progress();

      // Assert
      expect(progress, const Optional<LoopProgress>.empty());
    });

    test('should_tell_nothing_when_no_loop_plays', () async {
      // Arrange
      platform
        ..length = const Duration(seconds: 85)
        ..position = Duration.zero;

      // Act
      final progress = await AudioplayersBackend().progress();

      // Assert
      expect(progress, const Optional<LoopProgress>.empty());
    });

    test('should_stop_and_free_the_player_when_disposed', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playLooped(music);

      // Act
      await backend.dispose();

      // Assert
      expect(platform.callsOf('stop'), hasLength(1));
      expect(platform.callsOf('dispose'), hasLength(1));
    });

    test('should_not_sound_when_disposed_while_the_music_prepares', () async {
      // Arrange
      final backend = AudioplayersBackend();
      final release = platform.hold('setReleaseMode');
      final playing = backend.playLooped(music);
      await platform.untilCalled('setReleaseMode');

      // Act
      await backend.dispose();
      release();
      await playing;

      // Assert
      expect(platform.callsOf('resume'), isEmpty);
      expect(platform.callsOf('dispose'), hasLength(1));
    });

    // The plugin answers such a play with an error.
    test('should_not_sound_when_disposed_while_the_file_loads', () async {
      // Arrange
      final backend = AudioplayersBackend();
      final release = platform.hold('setSourceUrl');
      final playing = backend.playLooped(music);
      final failing = expectLater(playing, throwsException);
      await platform.untilCalled('setSourceUrl');

      // Act
      await backend.dispose();
      release();
      await failing;

      // Assert
      expect(platform.callsOf('resume'), isEmpty);
    });
  });

  group('AudioplayersBackend pause and resume', () {
    test('should_pause_the_music_player_when_the_loop_is_paused', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playLooped(music);
      final player = platform.playerIds.single;

      // Act
      await backend.pause();

      // Assert
      expect(platform.callsOf('pause', playerId: player), hasLength(1));
    });

    test('should_resume_the_music_player_when_the_loop_was_paused', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playLooped(music);
      await backend.pause();

      // Act
      await backend.resume();

      // Assert
      expect(platform.callsOf('resume'), hasLength(2));
      expect(platform.playerIds, hasLength(1));
    });

    test('should_send_nothing_when_paused_before_any_loop_started', () async {
      // Arrange
      final backend = AudioplayersBackend();

      // Act
      await backend.pause();
      await backend.resume();

      // Assert
      expect(platform.calls, isEmpty);
    });

    test('should_not_resume_when_the_loop_was_not_paused', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playLooped(music);

      // Act
      await backend.resume();

      // Assert
      expect(platform.callsOf('resume'), hasLength(1));
    });

    test(
      'should_not_resume_when_the_loop_was_stopped_after_the_pause',
      () async {
        // Arrange
        final backend = AudioplayersBackend();
        await backend.playLooped(music);
        await backend.pause();
        await backend.stop();

        // Act
        await backend.resume();

        // Assert
        expect(platform.callsOf('resume'), hasLength(1));
      },
    );

    test('should_resume_again_when_the_first_resume_failed', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playLooped(music);
      await backend.pause();
      platform.failNext('resume');
      await expectLater(backend.resume(), throwsA(isA<PlatformException>()));

      // Act
      await backend.resume();

      // Assert
      expect(platform.callsOf('resume'), hasLength(3));
    });

    test(
      'should_stay_silent_when_the_loop_is_stopped_after_a_failed_resume',
      () async {
        // Arrange
        final backend = AudioplayersBackend();
        await backend.playLooped(music);
        await backend.pause();
        platform.failNext('resume');
        await expectLater(backend.resume(), throwsA(isA<PlatformException>()));
        await backend.stop();

        // Act
        await backend.resume();

        // Assert
        expect(platform.callsOf('resume'), hasLength(2));
      },
    );

    test('should_pause_once_when_paused_twice', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playLooped(music);
      await backend.pause();

      // Act
      await backend.pause();

      // Assert
      expect(platform.callsOf('pause'), hasLength(1));
    });

    test(
      'should_end_paused_when_the_pause_arrives_while_the_music_prepares',
      () async {
        // Arrange
        final backend = AudioplayersBackend();
        final release = platform.hold('setReleaseMode');
        final playing = backend.playLooped(music);
        await platform.untilCalled('setReleaseMode');

        // Act
        await backend.pause();
        release();
        await playing;

        // Assert
        final last = platform.calls.lastWhere(
          (call) => call.method == 'pause' || call.method == 'resume',
        );
        expect(last.method, 'pause');
      },
    );
  });

  group('AudioplayersBackend prepare', () {
    final other = PluginSoundPlayer.effectFileOf('complete');

    test('should_load_without_sounding_when_effects_are_prepared', () async {
      // Arrange
      final backend = AudioplayersBackend(readyPlayers: 1);

      // Act
      await backend.prepare([effect, other]);

      // Assert
      expect(platform.playerIds, hasLength(2));
      expect(platform.callsOf('resume'), isEmpty);
    });

    test('should_load_nothing_more_when_a_prepared_effect_plays', () async {
      // Arrange
      final backend = AudioplayersBackend(readyPlayers: 1);
      await backend.prepare([effect]);

      // Act
      await backend.playOnce(effect);

      // Assert
      expect(platform.callsOf('resume'), hasLength(1));
      expect(platform.playerIds, hasLength(1));
    });

    test('should_let_go_of_the_rest_when_other_effects_are_prepared', () async {
      // Arrange
      final backend = AudioplayersBackend(readyPlayers: 1);
      await backend.prepare([effect]);
      final first = platform.playerIds.single;

      // Act
      await backend.prepare([other]);

      // Assert
      await platform.untilCalled('dispose');
      expect(platform.callsOf('dispose').single.playerId, first);
    });

    test('should_load_the_rest_when_one_effect_cannot_be_loaded', () async {
      // Arrange
      final backend = AudioplayersBackend(readyPlayers: 1);
      platform.failNext('setReleaseMode');

      // Act
      await backend.prepare([effect, other]);
      await backend.playOnce(other);

      // Assert
      expect(platform.callsOf('resume'), hasLength(1));
    });

    test('should_load_no_more_when_stop_arrives_while_preparing', () async {
      // Arrange
      final backend = AudioplayersBackend(readyPlayers: 1);
      final release = platform.hold('setSourceUrl');
      final preparing = backend.prepare([effect, other]);
      await platform.untilCalled('setSourceUrl');

      // Act
      final stopping = backend.stop();
      release();
      await Future.wait([preparing, stopping]);

      // Assert
      expect(platform.playerIds, hasLength(1));
      expect(platform.callsOf('dispose'), hasLength(1));
    });
  });

  group('AudioplayersBackend effects', () {
    test(
      'should_take_no_audio_focus_when_an_effect_mixes_with_others',
      () async {
        // Arrange
        final backend = AudioplayersBackend(mixWithOthers: true);

        // Act
        await backend.playOnce(effect);

        // Assert
        final contexts = platform.callsOf('setAudioContext');
        expect(contexts, isNotEmpty);
        for (final context in contexts) {
          expect(context.arguments['audioFocus'], AndroidAudioFocus.none.value);
        }
      },
    );

    test('should_play_with_the_given_volume_when_an_effect_starts', () async {
      // Arrange
      final backend = AudioplayersBackend(volume: 0.7);

      // Act
      await backend.playOnce(effect);

      // Assert
      expect(platform.callsOf('setVolume').single.arguments['volume'], 0.7);
      expect(platform.callsOf('resume'), hasLength(1));
    });

    test('should_play_at_the_new_volume_when_it_was_set_before', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.setVolume(0.3);

      // Act
      await backend.playOnce(effect);

      // Assert
      expect(platform.callsOf('setVolume').single.arguments['volume'], 0.3);
    });

    test('should_load_one_player_when_the_ready_players_is_one', () async {
      // Arrange
      final backend = AudioplayersBackend(readyPlayers: 1, keptPlayers: 2);

      // Act
      await backend.playOnce(effect);

      // Assert
      expect(platform.playerIds, hasLength(1));
    });

    test(
      'should_play_on_two_players_when_the_same_effect_starts_twice',
      () async {
        // Arrange
        final backend = AudioplayersBackend();

        // Act
        await Future.wait([backend.playOnce(effect), backend.playOnce(effect)]);

        // Assert
        final players = platform.callsOf('resume').map((c) => c.playerId);
        expect(players.toSet(), hasLength(2));
      },
    );

    test('should_dispose_every_pool_player_when_stopped', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playOnce(effect);

      // Act
      await backend.stop();

      // Assert
      final disposed = platform.callsOf('dispose').map((c) => c.playerId);
      expect(disposed.toSet(), platform.playerIds.toSet());
      expect(platform.playerIds, hasLength(2));
    });

    test('should_play_again_when_an_effect_starts_after_a_stop', () async {
      // Arrange
      final backend = AudioplayersBackend();
      await backend.playOnce(effect);
      await backend.stop();

      // Act
      await backend.playOnce(effect);

      // Assert
      expect(platform.callsOf('resume'), hasLength(2));
      expect(platform.playerIds, hasLength(4));
    });

    test('should_not_sound_and_should_dispose_when_stop_arrives_while_the_pool_loads', () async {
      // Arrange
      final backend = AudioplayersBackend();
      final release = platform.hold('setSourceUrl');
      final playing = backend.playOnce(effect);
      await platform.untilCalled('setSourceUrl');

      // Act
      final stopping = backend.stop();
      release();
      await Future.wait([playing, stopping]);

      // Assert
      expect(platform.callsOf('resume'), isEmpty);
      final disposed = platform.callsOf('dispose').map((c) => c.playerId);
      expect(disposed.toSet(), platform.playerIds.toSet());
    });
  });
}
