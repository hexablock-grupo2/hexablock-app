import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:test/test.dart';

import 'recording_sound_player.dart';

Iterable<String> _starting(RecordingSoundPlayer player, String prefix) =>
    player.calls.where((call) => call.startsWith(prefix));

void main() {
  late RecordingSoundPlayer music;
  late RecordingSoundPlayer effects;
  late AudioFacade audio;

  setUp(() {
    music = RecordingSoundPlayer();
    effects = RecordingSoundPlayer();
    audio = AudioFacade(music: music, effects: effects, musicSound: 'theme');
  });

  group('effects', () {
    test('should_play_effect_when_sound_not_muted', () async {
      // Arrange: effects are on by default.

      // Act
      await audio.playEffect('place');

      // Assert
      expect(effects.calls, ['play:place']);
    });

    test('should_not_play_effect_when_sound_muted', () async {
      // Arrange
      await audio.setSoundMuted(true);

      // Act
      await audio.playEffect('place');

      // Assert
      expect(_starting(effects, 'play'), isEmpty);
    });

    test('should_play_effect_again_when_sound_unmuted', () async {
      // Arrange
      await audio.setSoundMuted(true);
      await audio.setSoundMuted(false);

      // Act
      await audio.playEffect('place');

      // Assert
      expect(effects.calls, ['stop', 'play:place']);
    });

    test('should_keep_music_playing_when_sound_muted', () async {
      // Arrange
      await audio.startMusic();

      // Act
      await audio.setSoundMuted(true);

      // Assert
      expect(music.calls, ['loop:theme']);
    });
  });

  group('music', () {
    test('should_loop_music_when_music_started', () async {
      // Arrange: nothing is muted.

      // Act
      await audio.startMusic();

      // Assert
      expect(music.calls, ['loop:theme']);
    });

    test('should_not_loop_music_when_started_while_music_muted', () async {
      // Arrange
      await audio.setMusicMuted(true);

      // Act
      await audio.startMusic();

      // Assert
      expect(_starting(music, 'loop'), isEmpty);
    });

    test('should_stop_music_when_music_muted', () async {
      // Arrange
      await audio.startMusic();

      // Act
      await audio.setMusicMuted(true);

      // Assert
      expect(music.calls, ['loop:theme', 'stop']);
    });

    test('should_loop_music_again_when_music_unmuted', () async {
      // Arrange
      await audio.startMusic();
      await audio.setMusicMuted(true);

      // Act
      await audio.setMusicMuted(false);

      // Assert
      expect(music.calls, ['loop:theme', 'stop', 'loop:theme']);
    });

    test('should_loop_music_when_unmuted_after_start_while_muted', () async {
      // Arrange
      await audio.setMusicMuted(true);
      await audio.startMusic();

      // Act
      await audio.setMusicMuted(false);

      // Assert
      expect(music.calls, ['stop', 'loop:theme']);
    });

    test('should_stay_silent_when_music_unmuted_before_start', () async {
      // Arrange: the app has not asked for music yet.

      // Act
      await audio.setMusicMuted(false);

      // Assert
      expect(music.calls, isEmpty);
    });

    test('should_not_restart_music_when_already_unmuted', () async {
      // Arrange
      await audio.startMusic();

      // Act
      await audio.setMusicMuted(false);
      await audio.startMusic();

      // Assert
      expect(music.calls, ['loop:theme']);
    });

    test('should_not_touch_effects_when_music_muted', () async {
      // Arrange
      await audio.startMusic();

      // Act
      await audio.setMusicMuted(true);
      await audio.playEffect('place');

      // Assert
      expect(effects.calls, ['play:place']);
    });
  });

  group('failing players', () {
    final failing = <String, ISoundPlayer Function()>{
      'asynchronously': FailingSoundPlayer.new,
      'synchronously': ThrowingSoundPlayer.new,
    };

    for (final MapEntry(key: how, value: build) in failing.entries) {
      test('should_not_throw_when_player_fails_$how', () async {
        // Arrange
        final broken = AudioFacade(music: build(), effects: build());

        // Act
        Future<void> act() async {
          await broken.startMusic();
          await broken.playEffect('place');
          await broken.setSoundMuted(true);
          await broken.setMusicMuted(true);
          await broken.setMusicMuted(false);
        }

        // Assert
        await expectLater(act(), completes);
      });
    }
  });
}
