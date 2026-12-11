import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_rig.dart';
import '../../support/game_scripts.dart';

void main() {
  group('music', () {
    appTest('should_start_the_music_when_the_app_starts', (rig) async {
      // Act
      await rig.open();

      // Assert
      expect(rig.heard, ['music/guitar.ogg']);
    });

    appTest('should_draw_nothing_new_when_only_the_music_plays', (rig) async {
      // Act
      await rig.open();

      // Assert
      expect(rig.heard, ['music/guitar.ogg']);
      expect(rig.tester.binding.hasScheduledFrame, isFalse);
    });

    appTest('should_wait_for_the_first_tap_when_it_runs_in_a_browser', (
      rig,
    ) async {
      // Arrange
      await rig.open(musicWaitsForTap: true);
      final beforeTheTap = [...rig.heard];

      // Act
      await rig.tap(find.byTooltip('Settings'));

      // Assert
      expect(beforeTheTap, isEmpty);
      expect(rig.heard, ['music/guitar.ogg']);
    });

    appTest('should_stay_silent_when_the_music_was_muted_before', (rig) async {
      // Arrange
      rig.preferences.saveSettings(musicMuted: true);

      // Act
      await rig.open();

      // Assert
      expect(rig.heard, isEmpty);
    });

    appTest('should_stop_the_music_when_it_is_muted', (rig) async {
      // Arrange
      await rig.open();

      // Act
      await rig.toggleSetting('Mute music');

      // Assert
      expect(rig.musicCalls('stop'), 1);
    });

    appTest('should_start_the_music_again_when_it_is_unmuted', (rig) async {
      // Arrange
      await rig.open();
      await rig.toggleSetting('Mute music');

      // Act
      await rig.toggleSetting('Mute music');

      // Assert
      expect(rig.heard, ['music/guitar.ogg', 'music/guitar.ogg']);
    });

    appTest('should_hold_the_music_when_the_app_is_hidden', (rig) async {
      // Arrange
      await rig.open();

      // Act
      rig.tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.hidden,
      );
      await rig.settle();

      // Assert
      expect(rig.musicCalls('pause'), 1);
    });

    appTest('should_go_on_with_the_music_when_the_app_is_shown_again', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      rig.tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.hidden,
      );
      await rig.settle();
      final before = rig.musicCalls('resume');

      // Act
      rig.tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await rig.settle();

      // Assert
      expect(rig.musicCalls('resume') - before, 1);
    });

    appTest('should_stop_the_music_when_the_app_closes', (rig) async {
      // Arrange
      await rig.open();

      // Act
      await rig.close();

      // Assert
      expect(rig.musicCalls('stop'), 1);
    });

    appTest('should_play_the_saved_track_when_the_app_starts', (rig) async {
      // Arrange
      rig.preferences.saveSettings(musicTrack: 'piano');

      // Act
      await rig.open();

      // Assert
      expect(rig.heard, ['music/piano.ogg']);
    });

    appTest('should_play_the_first_track_when_the_saved_id_is_unknown', (
      rig,
    ) async {
      // Arrange
      rig.preferences.saveSettings(musicTrack: 'removed-track');

      // Act
      await rig.open();

      // Assert
      expect(rig.heard, ['music/guitar.ogg']);
    });

    appTest('should_stay_silent_when_a_version_1_0_0_file_muted_the_music', (
      rig,
    ) async {
      // Arrange: the exact file that version 1.0.0 wrote.
      rig.preferences.data['settings'] =
          '{"language":"es","soundMuted":true,"musicMuted":true}';

      // Act
      await rig.open();

      // Assert
      expect(rig.heard, isEmpty);
    });

    appTest('should_play_the_new_track_when_one_is_chosen', (rig) async {
      // Arrange
      await rig.open();
      final first = [...rig.heard];
      await rig.tap(find.byTooltip('Settings'));

      // Act
      await rig.tap(find.text('Piano'));

      // Assert: the piano has a player of its own and the guitar's is gone.
      expect(first, ['music/guitar.ogg']);
      expect(rig.heard, ['music/guitar.ogg', 'music/piano.ogg']);
      expect(rig.musicCalls('dispose'), 1);
    });

    appTest('should_draw_nothing_new_when_the_music_overlaps_its_repeat', (
      rig,
    ) async {
      // Arrange: a track that is four seconds from its end at the next look.
      const length = Duration(seconds: 85);
      rig.setMusicTime(length: length, position: Duration.zero);
      await rig.open();
      rig.setMusicTime(length: length, position: const Duration(seconds: 81));

      // Act
      await rig.tester.pump(const Duration(seconds: 81));
      rig.setMusicTime(length: length, position: Duration.zero);
      await rig.settle();

      // Assert
      expect(rig.heard, ['music/guitar.ogg', 'music/guitar.ogg']);
      expect(rig.musicCalls('dispose'), 0);
      expect(rig.tester.binding.hasScheduledFrame, isFalse);
    });

    appTest('should_be_silent_when_the_music_is_muted_while_it_overlaps', (
      rig,
    ) async {
      // Arrange
      const length = Duration(seconds: 85);
      rig.setMusicTime(length: length, position: Duration.zero);
      await rig.open();
      rig.setMusicTime(length: length, position: const Duration(seconds: 81));
      await rig.tester.pump(const Duration(seconds: 81));
      rig.setMusicTime(length: length, position: Duration.zero);
      await rig.settle();

      // Act
      await rig.toggleSetting('Mute music');

      // Assert
      expect(rig.heard, hasLength(2));
      expect(rig.musicCalls('dispose'), 2);
    });

    appTest('should_keep_the_chosen_track_when_the_app_is_opened_again', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));
      await rig.tap(find.text('Ukulele'));
      await rig.close();

      // Act
      await rig.open();

      // Assert
      expect(rig.heard.last, 'music/uke.ogg');
    });

    appTest('should_stay_silent_when_a_track_is_chosen_while_muted', (
      rig,
    ) async {
      // Arrange
      rig.preferences.saveSettings(musicMuted: true);
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));

      // Act
      await rig.tap(find.text('Piano'));

      // Assert
      expect(rig.heard, isEmpty);
    });
  });

  group('volume', () {
    /// Taps the bar [which] (0 for the sounds, 1 for the music) at [share] of
    /// its track, from 0 to 1.
    Future<void> tapBar(AppRig rig, int which, double share) async {
      final bar = find.byType(Slider).at(which);
      final rect = rig.tester.getRect(bar);
      const margin = 24.0;
      final x = rect.left + margin + share * (rect.width - 2 * margin);
      await rig.tester.tapAt(Offset(x, rect.center.dy));
      await rig.settle();
    }

    appTest('should_play_the_music_at_the_saved_volume_when_the_app_starts', (
      rig,
    ) async {
      // Arrange
      rig.preferences.saveSettings(musicVolume: 50);

      // Act
      await rig.open();

      // Assert
      expect(rig.volumesOf('music/guitar.ogg').last, closeTo(0.5 * 0.6, 1e-9));
    });

    appTest('should_play_the_music_close_to_the_old_volume_when_never_set', (
      rig,
    ) async {
      // Arrange
      rig.preferences.saveSettings();

      // Act
      await rig.open();

      // Assert
      expect(rig.volumesOf('music/guitar.ogg').last, closeTo(0.4, 0.05));
    });

    // should_play_a_sample_when_the_sounds_bar_is_released
    appTest(
      'should_play_the_sample_at_the_new_volume_when_the_bar_is_released',
      (rig) async {
        // Arrange
        await rig.open();
        await rig.tap(find.byTooltip('Settings'));

        // Act
        await tapBar(rig, 0, 0.3);

        // Assert
        expect(rig.tester.widget<Slider>(find.byType(Slider).first).value, 30);
        expect(rig.heardEffects, ['place.wav']);
        expect(rig.volumesOf('sfx/place.wav').last, closeTo(0.3, 1e-9));
      },
    );

    appTest('should_play_no_sample_when_the_sounds_are_muted', (rig) async {
      // Arrange
      rig.preferences.saveSettings(soundMuted: true);
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));

      // Act
      await tapBar(rig, 0, 0.3);

      // Assert
      expect(rig.heardEffects, isEmpty);
    });

    appTest('should_play_no_sample_when_the_music_bar_is_released', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));

      // Act
      await tapBar(rig, 1, 0.3);

      // Assert
      expect(rig.heardEffects, isEmpty);
      expect(rig.volumesOf('music/guitar.ogg').last, closeTo(0.3 * 0.6, 1e-9));
    });

    appTest('should_keep_the_volumes_when_the_app_is_opened_again', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));
      await tapBar(rig, 1, 0.3);
      await rig.close();

      // Act
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));

      // Assert
      expect(rig.tester.widget<Slider>(find.byType(Slider).at(1)).value, 30);
      expect(rig.tester.widget<Slider>(find.byType(Slider).first).value, 100);
    });
  });

  group('effects', () {
    for (final game in allGames) {
      appTest(
        'should_have_its_effects_loaded_when_a_game_opens (${game.title})',
        (rig) async {
          // Arrange
          await rig.open();

          // Act
          await game.start(rig);

          // Assert
          expect(
            rig.loadedEffects,
            containsAll({
              'pick.wav',
              'rejected.wav',
              'warn.wav',
              'win.wav',
              'lose.wav',
              game.firstSound,
              game.secondSound,
            }),
          );
          expect(rig.heardEffects, isEmpty);
        },
      );
    }

    appTest('should_load_no_effect_when_a_game_opens_while_muted', (rig) async {
      // Arrange
      rig.preferences.saveSettings(soundMuted: true);
      await rig.open();

      // Act
      await hexaLines.start(rig);

      // Assert
      expect(rig.loadedEffects, isEmpty);
    });

    appTest('should_play_no_effect_when_the_sound_was_muted_before', (
      rig,
    ) async {
      // Arrange
      rig.preferences.saveSettings(soundMuted: true);
      await rig.open();
      await hexaLines.start(rig);

      // Act
      await hexaLines.firstMove(rig);

      // Assert
      expect(rig.game.moves, 1);
      expect(rig.heard, ['music/guitar.ogg']);
    });

    appTest('should_cut_the_effects_when_the_sound_is_muted', (rig) async {
      // Arrange
      await rig.open();
      await hexaLines.start(rig);
      await hexaLines.firstMove(rig);
      await hexaLines.leave(rig);

      // Act
      await rig.toggleSetting('Mute sound effects');

      // Assert
      expect(rig.effectCalls('dispose'), greaterThan(0));
    });

    appTest('should_play_the_next_effect_when_the_sound_is_unmuted', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await hexaLines.start(rig);
      await hexaLines.firstMove(rig);
      await hexaLines.leave(rig);
      await rig.toggleSetting('Mute sound effects');
      await rig.toggleSetting('Mute sound effects');
      await hexaLines.goOn(rig);
      final before = rig.heardEffects.length;

      // Act
      await hexaLines.secondMove(rig);

      // Assert
      expect(rig.heardEffects.skip(before), contains(hexaLines.secondSound));
    });

    appTest('should_play_its_effect_when_a_move_is_refused', (rig) async {
      // Arrange
      await rig.open();
      await hexaLines.start(rig);
      await rig.placeFirstPiece(0, 0);
      final before = rig.heardEffects.length;

      // Act
      await rig.placeFirstPiece(0, 0);

      // Assert
      expect(rig.game.moves, 1);
      // The refused move and its card: the file that loads first sounds first.
      expect(
        rig.heardEffects.skip(before),
        unorderedEquals(['rejected.wav', 'warn.wav']),
      );
    });
  });
}
