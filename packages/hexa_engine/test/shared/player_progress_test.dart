import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

const game = GameId('hexa-x');

LevelProgress level({bool completed = true, int? best, int stars = 0}) =>
    LevelProgress(
      completed: completed,
      best: best == null ? const Optional.empty() : Optional.of(Score(best)),
      stars: stars,
    );

void main() {
  group('LevelProgress', () {
    test('should_keep_best_of_both_when_merging', () {
      // Arrange
      final local = level(completed: false, best: 300, stars: 1);
      final remote = level(best: 200, stars: 3);

      // Act
      final merged = local.merge(remote);

      // Assert
      expect(merged, level(best: 300, stars: 3));
    });

    test('should_be_completed_when_either_side_is_completed', () {
      // Arrange
      final done = level();
      final notDone = level(completed: false);

      // Act
      final first = done.merge(notDone);
      final second = notDone.merge(done);

      // Assert
      expect(first.completed, isTrue);
      expect(second.completed, isTrue);
    });

    test('should_keep_the_score_when_the_other_has_none', () {
      // Arrange
      final scored = level(best: 50);
      final unscored = level();

      // Act
      final first = scored.merge(unscored);
      final second = unscored.merge(scored);

      // Assert
      expect(first.best, const Optional.of(Score(50)));
      expect(second.best, const Optional.of(Score(50)));
    });

    test('should_have_no_score_when_neither_side_has_one', () {
      // Arrange
      final first = level();
      final second = level();

      // Act
      final merged = first.merge(second);

      // Assert
      expect(merged.best.isPresent, isFalse);
    });

    test('should_be_equal_when_all_fields_match', () {
      // Arrange
      final first = level(best: 5, stars: 2);
      final second = level(best: 5, stars: 2);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });

    test('should_not_be_equal_when_any_field_differs', () {
      // Arrange
      final base = level(best: 5, stars: 2);

      // Act
      final results = [
        base == level(completed: false, best: 5, stars: 2),
        base == level(best: 6, stars: 2),
        base == level(best: 5, stars: 3),
      ];

      // Assert
      expect(results, everyElement(isFalse));
    });
  });

  group('PlayerProgress', () {
    test('should_start_without_score_or_levels_when_empty', () {
      // Arrange
      final progress = PlayerProgress.empty(game);

      // Act
      final levels = progress.levels();

      // Assert
      expect(progress.gameId, game);
      expect(progress.bestScore.isPresent, isFalse);
      expect(levels, isEmpty);
      expect(progress.levelProgress(const LevelId('1')).isPresent, isFalse);
    });

    test('should_keep_old_progress_unchanged_when_best_score_is_set', () {
      // Arrange
      final progress = PlayerProgress.empty(game);

      // Act
      final updated = progress.withBestScore(const Score(9));

      // Assert
      expect(progress.bestScore.isPresent, isFalse);
      expect(updated.bestScore, const Optional.of(Score(9)));
    });

    test('should_keep_old_progress_unchanged_when_a_level_is_set', () {
      // Arrange
      final progress = PlayerProgress.empty(game);

      // Act
      final updated = progress.withLevel(const LevelId('1'), level(best: 4));

      // Assert
      expect(progress.levels(), isEmpty);
      expect(
        updated.levelProgress(const LevelId('1')),
        Optional.of(level(best: 4)),
      );
    });

    test('should_list_every_level_when_levels_are_read', () {
      // Arrange
      final progress = PlayerProgress.empty(game)
          .withLevel(const LevelId('1'), level(best: 1))
          .withLevel(const LevelId('2'), level(best: 2));

      // Act
      final levels = progress.levels();

      // Assert
      expect(levels.keys, {const LevelId('1'), const LevelId('2')});
    });

    test('should_not_allow_changing_levels_when_they_are_listed', () {
      // Arrange
      final progress = PlayerProgress.empty(game);

      // Act
      void act() => progress.levels()[const LevelId('1')] = level();

      // Assert
      expect(act, throwsUnsupportedError);
    });

    test('should_replace_the_level_when_it_is_set_again', () {
      // Arrange
      final progress = PlayerProgress.empty(game)
          .withLevel(const LevelId('1'), level(best: 1));

      // Act
      final updated = progress.withLevel(const LevelId('1'), level(best: 8));

      // Assert
      expect(updated.levels(), hasLength(1));
      expect(
        updated.levelProgress(const LevelId('1')),
        Optional.of(level(best: 8)),
      );
    });

    test('should_keep_best_of_both_when_merging_progress', () {
      // Arrange
      final local = PlayerProgress.empty(game)
          .withBestScore(const Score(100))
          .withLevel(const LevelId('1'), level(best: 50, stars: 1))
          .withLevel(const LevelId('2'), level(best: 70, stars: 2));
      final remote = PlayerProgress.empty(game)
          .withBestScore(const Score(90))
          .withLevel(const LevelId('1'), level(best: 60, stars: 3))
          .withLevel(const LevelId('3'), level(best: 10, stars: 1));

      // Act
      final merged = local.merge(remote);

      // Assert
      expect(merged.bestScore, const Optional.of(Score(100)));
      expect(
        merged.levelProgress(const LevelId('1')),
        Optional.of(level(best: 60, stars: 3)),
      );
      expect(
        merged.levelProgress(const LevelId('2')),
        Optional.of(level(best: 70, stars: 2)),
      );
      expect(
        merged.levelProgress(const LevelId('3')),
        Optional.of(level(best: 10, stars: 1)),
      );
    });

    test('should_take_the_remote_score_when_local_has_none', () {
      // Arrange
      final local = PlayerProgress.empty(game);
      final remote = PlayerProgress.empty(game).withBestScore(const Score(5));

      // Act
      final merged = local.merge(remote);

      // Assert
      expect(merged.bestScore, const Optional.of(Score(5)));
    });

    test('should_keep_both_sides_unchanged_when_merging', () {
      // Arrange
      final local = PlayerProgress.empty(game)
          .withLevel(const LevelId('1'), level(best: 50, stars: 1));
      final remote = PlayerProgress.empty(game)
          .withLevel(const LevelId('1'), level(best: 60, stars: 3));

      // Act
      final merged = local.merge(remote);

      // Assert
      expect(merged.levels(), hasLength(1));
      expect(
        local.levelProgress(const LevelId('1')),
        Optional.of(level(best: 50, stars: 1)),
      );
      expect(
        remote.levelProgress(const LevelId('1')),
        Optional.of(level(best: 60, stars: 3)),
      );
    });
  });
}
