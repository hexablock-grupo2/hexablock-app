import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../../support/app_rig.dart';

/// Every move that could be tried, whatever the game is.
Iterable<BoardGesture> _gestures(GameScreenState state) sync* {
  for (var item = 0; item < state.panel.tray.items.length; item++) {
    for (final cell in state.board.cells) {
      yield PlaceTrayItem(item, cell.q, cell.r);
    }
  }
  for (var direction = 0; direction < 6; direction++) {
    yield Swipe(direction * pi / 3);
  }
}

/// Plays a game of the open app to its end, always with the first move that is
/// allowed.
Future<GameResult> _playToTheEnd(
  AppRig rig,
  GameId id, {
  Optional<LevelId> level = const Optional.empty(),
}) async {
  final game = rig.games
      .all()
      .firstWhere((game) => game.descriptor().gameId == id)
      .createGameViewModel();
  await rig.tester.runAsync(() async {
    await game.start(level);
    for (var moves = 0; !game.state.finished && moves < 5000; moves++) {
      for (final gesture in _gestures(game.state)) {
        if ((await game.play(gesture)).isSuccess) {
          break;
        }
      }
    }
  });
  game.dispose();
  return switch (game.state.result) {
    Present(:final value) => value,
    Empty() => throw StateError('${id.value} did not end'),
  };
}

void main() {
  for (final id in const [GameId('hexa-lines'), GameId('hexa-merge')]) {
    appTest('should_keep_the_best_score_when_the_app_is_opened_again '
        '(${id.value})', (rig) async {
      // Arrange
      rig.preferences.saveSettings(soundMuted: true, musicMuted: true);
      await rig.open();
      final result = await _playToTheEnd(rig, id);
      await rig.close();

      // Act
      await rig.open();

      // Assert
      final progress = await rig.savedProgress(id);
      expect(result.score.points, isPositive);
      expect(progress.bestScore, Optional.of(result.score));
    });
  }

  appTest('should_keep_the_best_score_of_a_level_when_the_app_is_opened_again '
      '(hexa-sort)', (rig) async {
    // Arrange
    const id = GameId('hexa-sort');
    const level = LevelId('hexa-sort-01');
    rig.preferences.saveSettings(soundMuted: true, musicMuted: true);
    await rig.open();
    final result = await _playToTheEnd(
      rig,
      id,
      level: const Optional.of(level),
    );
    await rig.close();

    // Act
    await rig.open();

    // Assert
    final progress = (await rig.savedProgress(id)).levels()[level];
    expect(result.outcome, GameOutcome.victory);
    expect(progress?.best, Optional.of(result.score));
  });
}
