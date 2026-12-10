import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/board_helpers.dart';
import '../support/fake_variant.dart';

void main() {
  group('BonusMultiplierScoring', () {
    PebbleState stateWith(Map<HexCoord, Pebble> cells) =>
        PebbleState(boardWith(1, cells));

    const noStats = PlayStats(moves: 1, elapsed: Duration.zero);

    test('should_multiply_inner_points_when_decorating_a_policy', () {
      // Arrange
      final scoring = BonusMultiplierScoring(PebbleScoring(), 3);
      final before = stateWith({});
      final after = stateWith({HexCoord.origin: const Pebble(4)});

      // Act
      final points = scoring.score(before, after, const [], noStats);

      // Assert
      expect(points, const Score(12));
    });

    test('should_keep_inner_points_when_multiplier_is_one', () {
      // Arrange
      final scoring = BonusMultiplierScoring(PebbleScoring(), 1);
      final after = stateWith({HexCoord.origin: const Pebble(4)});

      // Act
      final points = scoring.score(stateWith({}), after, const [], noStats);

      // Assert
      expect(points, const Score(4));
    });

    test('should_stay_at_zero_when_inner_policy_gives_no_points', () {
      // Arrange
      final scoring = BonusMultiplierScoring(PebbleScoring(), 5);
      final state = stateWith({HexCoord.origin: const Pebble(4)});

      // Act
      final points = scoring.score(state, state, const [], noStats);

      // Assert
      expect(points, Score.zero);
    });

    test('should_pass_the_turn_to_the_inner_policy_when_scoring', () {
      // Arrange
      final inner = PebbleScoring();
      final scoring = BonusMultiplierScoring(inner, 2);
      final events = [const PebbleSettled()];
      const stats = PlayStats(moves: 7, elapsed: Duration(seconds: 3));

      // Act
      final points = scoring.score(stateWith({}), stateWith({}), events, stats);

      // Assert
      expect(points, Score.zero);
      expect(inner.lastEvents, events);
      expect(inner.lastStats?.moves, 7);
      expect(inner.lastStats?.elapsed, const Duration(seconds: 3));
    });

    test('should_throw_argument_error_when_multiplier_is_below_one', () {
      // Arrange
      BonusMultiplierScoring<PebbleState> build(int multiplier) =>
          BonusMultiplierScoring(PebbleScoring(), multiplier);

      // Act
      void zero() => build(0);
      void negative() => build(-2);

      // Assert
      expect(zero, throwsArgumentError);
      expect(negative, throwsArgumentError);
    });
  });

  group('ScoreStarRating', () {
    const rating = ScoreStarRating([Score(1000), Score(1500), Score(2000)]);

    test('should_give_two_stars_when_score_reaches_second_limit', () {
      // Arrange
      const score = Score(1700);

      // Act
      final stars = rating.rate(score);

      // Assert
      expect(stars, 2);
    });

    test('should_give_no_star_when_score_is_below_first_limit', () {
      // Arrange
      const score = Score(999);

      // Act
      final stars = rating.rate(score);

      // Assert
      expect(stars, 0);
    });

    test('should_give_a_star_when_score_is_exactly_the_limit', () {
      // Arrange
      const scores = [Score(1000), Score(1500), Score(2000)];

      // Act
      final stars = scores.map(rating.rate).toList();

      // Assert
      expect(stars, [1, 2, 3]);
    });

    test('should_give_every_star_when_score_is_far_above_the_last_limit', () {
      // Arrange
      const score = Score(1000000);

      // Act
      final stars = rating.rate(score);

      // Assert
      expect(stars, 3);
    });

    test('should_give_the_same_stars_when_limits_are_not_sorted', () {
      // Arrange
      const unsorted = ScoreStarRating([Score(2000), Score(1000), Score(1500)]);

      // Act
      final stars = [
        const Score(900),
        const Score(1700),
        const Score(2500),
      ].map(unsorted.rate);

      // Assert
      expect(stars, [0, 2, 3]);
    });

    test('should_give_no_stars_when_there_are_no_limits', () {
      // Arrange
      const none = ScoreStarRating([]);

      // Act
      final stars = none.rate(const Score(5000));

      // Assert
      expect(stars, 0);
    });

    test('should_give_a_star_when_score_is_zero_and_limit_is_zero', () {
      // Arrange
      const free = ScoreStarRating([Score(0)]);

      // Act
      final stars = free.rate(Score.zero);

      // Assert
      expect(stars, 1);
    });

    test('should_give_more_stars_when_a_bonus_multiplies_the_points', () {
      // Arrange
      const base = Score(600);
      final doubled = BonusMultiplierScoring(PebbleScoring(), 2);
      final after = PebbleState(
        boardWith(1, {HexCoord.origin: const Pebble(600)}),
      );

      // Act
      final points = doubled.score(
        PebbleState(boardWith(1, {})),
        after,
        const [],
        const PlayStats(moves: 1, elapsed: Duration.zero),
      );

      // Assert
      expect(rating.rate(base), 0);
      expect(rating.rate(points), 1);
    });
  });
}
