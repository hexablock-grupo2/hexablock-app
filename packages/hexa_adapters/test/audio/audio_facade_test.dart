import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:test/test.dart';

import 'recording_sound_player.dart';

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
    // should_play_effect_when_sound_not_muted
    test('should_play_effect_when_sound_not_muted', () async {
      // Arrange: effects are on by default.

      // Act
      await audio.playEffect('place');

      // Assert
      expect(effects.calls, ['play:place']);
    });

    // should_not_play_effect_when_sound_muted
    test('should_not_play_effect_when_sound_muted', () async {
      // Arrange
      await audio.setSoundMuted(true);

      // Act
      await audio.playEffect('place');

      // Assert
      expect(effects.calls, ['stop']);
    });

    // should_play_effect_again_when_sound_unmuted
    test('should_play_effect_again_when_sound_unmuted', () async {
      // Arrange
      await audio.setSoundMuted(true);
      await audio.setSoundMuted(false);

      // Act
      await audio.playEffect('place');

      // Assert
      expect(effects.calls, ['stop', 'play:place']);
    });

    // should_keep_music_playing_when_sound_muted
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
    // should_loop_music_when_music_started
    test('should_loop_music_when_music_started', () async {
      // Arrange: nothing is muted.

      // Act
      await audio.startMusic();

      // Assert
      expect(music.calls, ['loop:theme']);
    });

    // should_not_loop_music_when_started_while_music_muted
    test('should_not_loop_music_when_started_while_music_muted', () async {
      // Arrange
      await audio.setMusicMuted(true);

      // Act
      await audio.startMusic();

      // Assert
      expect(music.calls, ['stop']);
    });

    // should_stop_music_when_music_muted
    test('should_stop_music_when_music_muted', () async {
      // Arrange
      await audio.startMusic();

      // Act
      await audio.setMusicMuted(true);

      // Assert
      expect(music.calls, ['loop:theme', 'stop']);
    });

    // should_loop_music_again_when_music_unmuted
    test('should_loop_music_again_when_music_unmuted', () async {
      // Arrange
      await audio.startMusic();
      await audio.setMusicMuted(true);

      // Act
      await audio.setMusicMuted(false);

      // Assert
      expect(music.calls, ['loop:theme', 'stop', 'loop:theme']);
    });

    // should_loop_music_when_unmuted_after_start_while_muted
    test('should_loop_music_when_unmuted_after_start_while_muted', () async {
      // Arrange
      await audio.setMusicMuted(true);
      await audio.startMusic();

      // Act
      await audio.setMusicMuted(false);

      // Assert
      expect(music.calls, ['stop', 'loop:theme']);
    });

    // should_stay_silent_when_music_unmuted_before_start
    test('should_stay_silent_when_music_unmuted_before_start', () async {
      // Arrange: the app has not asked for music yet.

      // Act
      await audio.setMusicMuted(false);

      // Assert
      expect(music.calls, isEmpty);
    });

    // should_not_touch_effects_when_music_muted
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
}
