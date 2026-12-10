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
      expect(rig.heard, ['music/loop.wav']);
    });

    appTest('should_draw_nothing_new_when_only_the_music_plays', (rig) async {
      // Act
      await rig.open();

      // Assert
      expect(rig.heard, ['music/loop.wav']);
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
      expect(rig.heard, ['music/loop.wav']);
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
      expect(rig.heard, ['music/loop.wav', 'music/loop.wav']);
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
  });

  group('effects', () {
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
      expect(rig.heard, ['music/loop.wav']);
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

      // Act
      await rig.placeFirstPiece(0, 0);

      // Assert
      expect(rig.game.moves, 1);
      expect(rig.heardEffects.last, 'rejected.wav');
    });
  });
}
