import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';
import 'package:hexablock_app/frameworks/presentation/result/result_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_rig.dart';
import '../../support/board_tap.dart';
import '../../support/game_scripts.dart';

void main() {
  for (final script in allGames) {
    group(script.title, () {
      appTest('should_play_its_effect_when_a_move_is_made', (rig) async {
        // Arrange
        await rig.open();
        await script.start(rig);

        // Act
        await script.firstMove(rig);

        // Assert
        expect(rig.game.moves, 1);
        expect(rig.heardEffects, contains(script.firstSound));
      });

      appTest('should_play_no_effect_when_the_sound_is_muted', (rig) async {
        // Arrange
        await rig.open();
        await rig.toggleSetting('Mute sound effects');
        await script.start(rig);

        // Act
        await script.firstMove(rig);

        // Assert
        expect(rig.game.moves, 1);
        expect(rig.heardEffects, isEmpty);
      });

      appTest('should_show_the_same_game_when_the_app_is_opened_again', (
        rig,
      ) async {
        // Arrange
        await rig.open();
        await script.start(rig);
        await script.firstMove(rig);
        final before = rig.game;
        await rig.close();

        // Act
        await rig.open();
        await script.goOn(rig);

        // Assert
        expect(rig.game.board, before.board);
        expect(rig.game.panel, before.panel);
        expect(rig.game.moves, 1);
        expect(rig.game.paused, isFalse);
      });

      appTest('should_play_its_effect_when_the_app_is_opened_again', (
        rig,
      ) async {
        // Arrange
        await rig.open();
        await script.start(rig);
        await script.firstMove(rig);
        await rig.close();
        await rig.open();
        await script.goOn(rig);
        final before = rig.heardEffects.length;

        // Act
        await script.secondMove(rig);

        // Assert
        expect(rig.game.moves, 2);
        expect(rig.heardEffects.skip(before), contains(script.secondSound));
      });

      appTest('should_play_its_effect_once_when_the_game_was_left', (
        rig,
      ) async {
        // Arrange
        await rig.open();
        await script.start(rig);
        await script.firstMove(rig);
        await script.leave(rig);
        await script.goOn(rig);
        final before = rig.heardEffects.length;

        // Act
        await script.secondMove(rig);

        // Assert
        expect(rig.game.moves, 2);
        expect(
          rig.heardEffects.skip(before).where((f) => f == script.secondSound),
          hasLength(1),
        );
      });

      appTest('should_log_only_how_many_when_the_moves_are_checked', (
        rig,
      ) async {
        // Arrange
        await rig.open();

        // Act
        await script.start(rig);

        // Assert
        final lines = rig.logger.lines.where((l) => l.startsWith('CheckMoves'));
        expect(lines.first, matches(r' started: \d+ moves$'));
        expect(lines.last, matches(r' succeeded in \d+ ms: \d+ allowed$'));
      });
    });
  }

  group('the end of a level', () {
    appTest('should_play_only_the_end_sound_when_the_level_is_finished', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await hexaFit.start(rig);

      // Act
      await finishFirstFitLevel(rig);

      // Assert
      expect(find.byType(ResultScreen), findsOneWidget);
      expect(rig.heardEffects.where((file) => file != 'pick.wav'), [
        'fit-place.wav',
        'fit-place.wav',
        'win.wav',
      ]);
    });

    appTest('should_keep_the_result_when_the_player_leaves_before_it_opens', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await hexaFit.start(rig);
      await rig.placeFirstPiece(0, 0);
      await rig.tap(find.byType(Draggable<int>).first);
      await rig.tester.tapAt(boardCellCenter(rig.tester, 2, 0));
      while (!rig.game.finished) {
        await rig.tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await rig.tester.pump(const Duration(milliseconds: 1));
      }

      // Act
      await rig.goBack();
      await rig.waitForResult();

      // Assert
      expect(find.byType(GameScreen), findsNothing);
      expect(find.byType(ResultScreen), findsNothing);
      expect(find.text('2'), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsNWidgets(13));
      final progress = await rig.savedProgress(const GameId('hexa-fit'));
      expect(progress.levels(), contains(const LevelId('hexa-fit-01')));
    });

    appTest('should_start_the_next_level_when_next_level_is_tapped', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await hexaFit.start(rig);
      await finishFirstFitLevel(rig);

      // Act
      await rig.tap(find.text('Next level'));

      // Assert
      expect(find.byType(GameScreen), findsOneWidget);
      expect('${rig.game.levelId}', contains('hexa-fit-02'));
      expect(rig.game.moves, 0);
    });

    appTest('should_unlock_the_next_level_when_the_level_is_finished', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await hexaFit.start(rig);
      await finishFirstFitLevel(rig);
      await rig.tap(find.text('Back to home'));

      // Act
      await rig.tap(rig.cardButton('HEXA FIT', 'Play'));

      // Assert
      expect(find.text('2'), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsNWidgets(13));
    });
  });
}
