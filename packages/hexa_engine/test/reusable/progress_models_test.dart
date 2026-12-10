import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

const endless = GameId('score-game');
const fit = GameId('levels-game');
const other = GameId('other');

GameResult endlessResult(
  int points, {
  GameOutcome outcome = GameOutcome.defeat,
  GameId gameId = endless,
}) => GameResult(
  gameId: gameId,
  levelId: const Optional.empty(),
  outcome: outcome,
  score: Score(points),
  stars: const Optional.empty(),
);

GameResult levelResult(
  String level,
  int points, {
  GameOutcome outcome = GameOutcome.victory,
  Optional<int> stars = const Optional.empty(),
  GameId gameId = fit,
}) => GameResult(
  gameId: gameId,
  levelId: Optional.of(LevelId(level)),
  outcome: outcome,
  score: Score(points),
  stars: stars,
);

LevelProgress? levelOf(PlayerProgress progress, String level) =>
    switch (progress.levelProgress(LevelId(level))) {
      Present(:final value) => value,
      Empty() => null,
    };

void main() {
  group('HighScoreProgressModel', () {
    const model = HighScoreProgressModel();

    test('should_record_score_when_there_is_no_best_score_yet', () {
      // Arrange
      final progress = PlayerProgress.empty(endless);

      // Act
      final updated = model.record(progress, endlessResult(120));

      // Assert
      expect(updated.bestScore, const Optional.of(Score(120)));
    });

    test('should_record_zero_when_the_first_game_scores_nothing', () {
      // Arrange
      final progress = PlayerProgress.empty(endless);

      // Act
      final updated = model.record(progress, endlessResult(0));

      // Assert
      expect(updated.bestScore, const Optional.of(Score.zero));
    });

    test('should_keep_best_score_when_new_score_is_lower', () {
      // Arrange
      final progress = model.record(
        PlayerProgress.empty(endless),
        endlessResult(500),
      );

      // Act
      final updated = model.record(progress, endlessResult(300));

      // Assert
      expect(updated.bestScore, const Optional.of(Score(500)));
    });

    test('should_keep_best_score_when_new_score_is_equal', () {
      // Arrange
      final progress = model.record(
        PlayerProgress.empty(endless),
        endlessResult(500),
      );

      // Act
      final updated = model.record(progress, endlessResult(500));

      // Assert
      expect(updated.bestScore, const Optional.of(Score(500)));
    });

    test('should_replace_best_score_when_new_score_is_higher', () {
      // Arrange
      final progress = model.record(
        PlayerProgress.empty(endless),
        endlessResult(500),
      );

      // Act
      final updated = model.record(progress, endlessResult(900));

      // Assert
      expect(updated.bestScore, const Optional.of(Score(900)));
    });

    test('should_record_score_when_game_is_lost', () {
      // Arrange
      final progress = PlayerProgress.empty(endless);

      // Act
      final updated = model.record(
        progress,
        endlessResult(75, outcome: GameOutcome.defeat),
      );

      // Assert
      expect(updated.bestScore, const Optional.of(Score(75)));
    });

    test('should_keep_old_progress_unchanged_when_a_score_is_recorded', () {
      // Arrange
      final progress = PlayerProgress.empty(endless);

      // Act
      final updated = model.record(progress, endlessResult(75));

      // Assert
      expect(progress.bestScore.isPresent, isFalse);
      expect(updated, isNot(same(progress)));
    });

    test('should_throw_when_result_belongs_to_another_variant', () {
      // Arrange
      final progress = PlayerProgress.empty(endless);

      // Act
      void act() => model.record(progress, endlessResult(10, gameId: other));

      // Assert
      expect(act, throwsArgumentError);
    });
  });

  group('LevelsProgressModel with stars', () {
    const model = LevelsProgressModel.withStars();

    test('should_complete_level_when_game_is_won', () {
      // Arrange
      final progress = PlayerProgress.empty(fit);

      // Act
      final updated = model.record(
        progress,
        levelResult('1', 800, stars: const Optional.of(2)),
      );

      // Assert
      final level = levelOf(updated, '1');
      expect(level?.completed, isTrue);
      expect(level?.best, const Optional.of(Score(800)));
      expect(level?.stars, 2);
    });

    test('should_change_nothing_when_game_is_lost', () {
      // Arrange
      final progress = PlayerProgress.empty(fit);

      // Act
      final updated = model.record(
        progress,
        levelResult('1', 800, outcome: GameOutcome.defeat),
      );

      // Assert
      expect(updated, same(progress));
      expect(levelOf(updated, '1'), isNull);
    });

    test('should_keep_completed_level_when_a_later_replay_is_lost', () {
      // Arrange
      final won = model.record(
        PlayerProgress.empty(fit),
        levelResult('1', 800, stars: const Optional.of(3)),
      );

      // Act
      final updated = model.record(
        won,
        levelResult('1', 10, outcome: GameOutcome.defeat),
      );

      // Assert
      expect(levelOf(updated, '1')?.completed, isTrue);
      expect(levelOf(updated, '1')?.stars, 3);
    });

    test('should_keep_best_stars_when_level_is_replayed', () {
      // Arrange
      final first = model.record(
        PlayerProgress.empty(fit),
        levelResult('1', 800, stars: const Optional.of(3)),
      );

      // Act
      final updated = model.record(
        first,
        levelResult('1', 400, stars: const Optional.of(1)),
      );

      // Assert
      expect(levelOf(updated, '1')?.stars, 3);
      expect(levelOf(updated, '1')?.best, const Optional.of(Score(800)));
    });

    test('should_raise_stars_and_score_when_replay_is_better', () {
      // Arrange
      final first = model.record(
        PlayerProgress.empty(fit),
        levelResult('1', 400, stars: const Optional.of(1)),
      );

      // Act
      final updated = model.record(
        first,
        levelResult('1', 900, stars: const Optional.of(3)),
      );

      // Assert
      expect(levelOf(updated, '1')?.stars, 3);
      expect(levelOf(updated, '1')?.best, const Optional.of(Score(900)));
    });

    test('should_keep_other_levels_when_one_level_is_recorded', () {
      // Arrange
      final first = model.record(
        PlayerProgress.empty(fit),
        levelResult('1', 400, stars: const Optional.of(1)),
      );

      // Act
      final updated = model.record(
        first,
        levelResult('2', 300, stars: const Optional.of(2)),
      );

      // Assert
      expect(levelOf(updated, '1')?.stars, 1);
      expect(levelOf(updated, '2')?.stars, 2);
      expect(updated.levels(), hasLength(2));
    });

    test('should_record_no_stars_when_a_won_result_has_none', () {
      // Arrange
      final progress = PlayerProgress.empty(fit);

      // Act
      final updated = model.record(progress, levelResult('1', 800));

      // Assert
      expect(levelOf(updated, '1')?.completed, isTrue);
      expect(levelOf(updated, '1')?.stars, 0);
    });

    test('should_throw_when_result_has_no_level', () {
      // Arrange
      final progress = PlayerProgress.empty(fit);

      // Act
      void act() => model.record(progress, endlessResult(5, gameId: fit));

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_throw_when_result_belongs_to_another_variant', () {
      // Arrange
      final progress = PlayerProgress.empty(fit);

      // Act
      void act() => model.record(progress, levelResult('1', 5, gameId: other));

      // Assert
      expect(act, throwsArgumentError);
    });
  });

  group('LevelsProgressModel without stars', () {
    const model = LevelsProgressModel.withoutStars();

    test('should_record_no_stars_when_the_variant_has_none', () {
      // Arrange
      final progress = PlayerProgress.empty(fit);

      // Act
      final updated = model.record(
        progress,
        levelResult('1', 300, stars: const Optional.of(3)),
      );

      // Assert
      expect(levelOf(updated, '1')?.completed, isTrue);
      expect(levelOf(updated, '1')?.stars, 0);
      expect(levelOf(updated, '1')?.best, const Optional.of(Score(300)));
    });
  });

  group('unlocking levels', () {
    const model = LevelsProgressModel.withStars();
    const ordered = [LevelId('1'), LevelId('2'), LevelId('3')];

    PlayerProgress completed(List<String> levels) {
      var progress = PlayerProgress.empty(fit);
      for (final level in levels) {
        progress = model.record(progress, levelResult(level, 100));
      }
      return progress;
    }

    test('should_unlock_first_level_when_nothing_is_completed', () {
      // Arrange
      final progress = PlayerProgress.empty(fit);

      // Act
      final open = model.isUnlocked(progress, const LevelId('1'), ordered);

      // Assert
      expect(open, isTrue);
    });

    test('should_lock_second_level_when_first_is_not_completed', () {
      // Arrange
      final progress = PlayerProgress.empty(fit);

      // Act
      final open = model.isUnlocked(progress, const LevelId('2'), ordered);

      // Assert
      expect(open, isFalse);
    });

    test('should_unlock_next_level_when_previous_is_completed', () {
      // Arrange
      final progress = completed(['1']);

      // Act
      final open = model.isUnlocked(progress, const LevelId('2'), ordered);

      // Assert
      expect(open, isTrue);
    });

    test('should_keep_third_level_locked_when_only_the_first_is_completed', () {
      // Arrange
      final progress = completed(['1']);

      // Act
      final open = model.isUnlocked(progress, const LevelId('3'), ordered);

      // Assert
      expect(open, isFalse);
    });

    test('should_unlock_the_chain_when_levels_are_completed_in_order', () {
      // Arrange
      final progress = completed(['1', '2']);

      // Act
      final open = model.isUnlocked(progress, const LevelId('3'), ordered);

      // Assert
      expect(open, isTrue);
    });

    test(
      'should_keep_a_completed_level_open_when_the_previous_is_not_completed',
      () {
        // Arrange
        final progress = completed(['3']);

        // Act
        final open = model.isUnlocked(progress, const LevelId('3'), ordered);

        // Assert
        expect(open, isTrue);
      },
    );

    test('should_not_unlock_level_when_a_defeat_was_the_only_result', () {
      // Arrange
      final progress = model.record(
        PlayerProgress.empty(fit),
        levelResult('1', 100, outcome: GameOutcome.defeat),
      );

      // Act
      final open = model.isUnlocked(progress, const LevelId('2'), ordered);

      // Assert
      expect(open, isFalse);
    });

    test('should_lock_level_when_it_is_not_in_the_playing_order', () {
      // Arrange
      final progress = completed(['1', '2', '3']);

      // Act
      final open = model.isUnlocked(progress, const LevelId('9'), ordered);

      // Assert
      expect(open, isFalse);
    });

    test('should_lock_every_level_when_the_playing_order_is_empty', () {
      // Arrange
      final progress = PlayerProgress.empty(fit);

      // Act
      final open = model.isUnlocked(progress, const LevelId('1'), const []);

      // Assert
      expect(open, isFalse);
    });
  });
}
