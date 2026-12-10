import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

LevelProgress _won({int? points, int stars = 0, bool completed = true}) =>
    LevelProgress(
      completed: completed,
      best: points == null
          ? const Optional.empty()
          : Optional.of(Score(points)),
      stars: stars,
    );

PlayerProgress _levels(String gameId, Map<String, LevelProgress> levels) {
  var progress = PlayerProgress.empty(GameId(gameId));
  levels.forEach((id, won) {
    progress = progress.withLevel(LevelId(id), won);
  });
  return progress;
}

PlayerProgress _endless(String gameId, int? points) {
  final empty = PlayerProgress.empty(GameId(gameId));
  return points == null ? empty : empty.withBestScore(Score(points));
}

void main() {
  group('EndlessScoreSubmission', () {
    test('should_send_defeat_with_score_when_lines_has_a_best_score', () {
      // Arrange
      const submission = EndlessScoreSubmission();

      // Act
      final results = submission.resultsOf(_endless('hexa-lines', 120));

      // Assert
      expect(results, hasLength(1));
      expect(results.single.gameId, 'hexa-lines');
      expect(results.single.outcome, GameOutcome.defeat);
      expect(results.single.score, const Optional.of(120));
      expect(results.single.levelId, const Optional<String>.empty());
      expect(results.single.stars, const Optional<int>.empty());
    });

    test('should_send_the_game_id_of_the_progress_when_merge', () {
      // Arrange
      const submission = EndlessScoreSubmission();

      // Act
      final results = submission.resultsOf(_endless('hexa-merge', 2048));

      // Assert
      expect(results.single.gameId, 'hexa-merge');
      expect(results.single.score, const Optional.of(2048));
    });

    test('should_send_a_score_of_zero_when_the_best_score_is_zero', () {
      // Arrange
      const submission = EndlessScoreSubmission();

      // Act
      final results = submission.resultsOf(_endless('hexa-lines', 0));

      // Assert
      expect(results.single.score, const Optional.of(0));
    });

    test('should_send_nothing_when_no_game_was_finished', () {
      // Arrange
      const submission = EndlessScoreSubmission();

      // Act
      final results = submission.resultsOf(_endless('hexa-lines', null));

      // Assert
      expect(results, isEmpty);
    });
  });

  group('LevelScoreSubmission', () {
    test('should_send_victory_with_level_and_score_when_sort_level_won', () {
      // Arrange
      const submission = LevelScoreSubmission();
      final progress = _levels('hexa-sort', {
        'hexa-sort-01': _won(points: 320),
      });

      // Act
      final results = submission.resultsOf(progress);

      // Assert
      expect(results, hasLength(1));
      expect(results.single.gameId, 'hexa-sort');
      expect(results.single.levelId, const Optional.of('hexa-sort-01'));
      expect(results.single.outcome, GameOutcome.victory);
      expect(results.single.score, const Optional.of(320));
      expect(results.single.stars, const Optional<int>.empty());
    });

    test('should_skip_uncompleted_levels_when_sort_progress', () {
      // Arrange
      const submission = LevelScoreSubmission();
      final progress = _levels('hexa-sort', {
        'hexa-sort-01': _won(points: 320),
        'hexa-sort-02': _won(points: 10, completed: false),
      });

      // Act
      final results = submission.resultsOf(progress);

      // Assert
      expect(
        [for (final r in results) r.levelId],
        [const Optional.of('hexa-sort-01')],
      );
    });

    test('should_skip_levels_without_score_when_sort_progress', () {
      // Arrange
      const submission = LevelScoreSubmission();
      final progress = _levels('hexa-sort', {'hexa-sort-01': _won()});

      // Act
      final results = submission.resultsOf(progress);

      // Assert
      expect(results, isEmpty);
    });

    test('should_list_levels_in_id_order_when_several_are_won', () {
      // Arrange
      const submission = LevelScoreSubmission();
      final progress = _levels('hexa-sort', {
        'hexa-sort-02': _won(points: 2),
        'hexa-sort-01': _won(points: 1),
      });

      // Act
      final results = submission.resultsOf(progress);

      // Assert
      expect(
        [for (final r in results) r.score],
        [const Optional.of(1), const Optional.of(2)],
      );
    });
  });

  group('LevelStarsSubmission', () {
    test('should_have_stars_and_no_score_when_fit_level_won', () {
      // Arrange
      const submission = LevelStarsSubmission();
      final progress = _levels('hexa-fit', {
        'hexa-fit-01': _won(points: 1500, stars: 2),
      });

      // Act
      final results = submission.resultsOf(progress);

      // Assert
      expect(results, hasLength(1));
      expect(results.single.gameId, 'hexa-fit');
      expect(results.single.levelId, const Optional.of('hexa-fit-01'));
      expect(results.single.outcome, GameOutcome.victory);
      expect(results.single.stars, const Optional.of(2));
      expect(results.single.score, const Optional<int>.empty());
    });

    test('should_skip_uncompleted_levels_when_fit_progress', () {
      // Arrange
      const submission = LevelStarsSubmission();
      final progress = _levels('hexa-fit', {
        'hexa-fit-01': _won(stars: 3),
        'hexa-fit-02': _won(stars: 1, completed: false),
      });

      // Act
      final results = submission.resultsOf(progress);

      // Assert
      expect(results, hasLength(1));
      expect(results.single.levelId, const Optional.of('hexa-fit-01'));
    });

    test('should_send_nothing_when_no_fit_level_is_completed', () {
      // Arrange
      const submission = LevelStarsSubmission();
      final progress = PlayerProgress.empty(const GameId('hexa-fit'));

      // Act
      final results = submission.resultsOf(progress);

      // Assert
      expect(results, isEmpty);
    });
  });
}
