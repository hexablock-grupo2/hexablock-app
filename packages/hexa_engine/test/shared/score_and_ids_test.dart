import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  group('Score', () {
    test('should_start_at_zero_when_using_the_zero_score', () {
      // Arrange
      const zero = Score.zero;

      // Act
      final points = zero.points;

      // Assert
      expect(points, 0);
    });

    test('should_add_points_when_scores_are_summed', () {
      // Arrange
      const first = Score(10);
      const second = Score(5);

      // Act
      final sum = first.plus(second);

      // Assert
      expect(sum, const Score(15));
      expect(first, const Score(10));
    });

    test('should_be_higher_only_when_points_are_strictly_greater', () {
      // Arrange
      const low = Score(3);
      const high = Score(4);

      // Act
      final results = [
        high.isHigherThan(low),
        low.isHigherThan(high),
        low.isHigherThan(const Score(3)),
      ];

      // Assert
      expect(results, [true, false, false]);
    });

    test('should_be_equal_when_points_match', () {
      // Arrange
      const first = Score(7);
      const second = Score(7);

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
      expect(first == const Score(8), isFalse);
    });

    test('should_describe_itself_when_converted_to_text', () {
      // Arrange
      const score = Score(7);

      // Act
      final text = score.toString();

      // Assert
      expect(text, 'Score(7)');
    });

    test('should_pick_the_higher_when_both_scores_are_present', () {
      // Arrange
      const low = Optional.of(Score(3));
      const high = Optional.of(Score(9));

      // Act
      final forward = Score.higherOf(low, high);
      final backward = Score.higherOf(high, low);

      // Assert
      expect(forward, high);
      expect(backward, high);
    });

    test('should_pick_the_present_one_when_the_other_is_missing', () {
      // Arrange
      const present = Optional.of(Score(0));
      const missing = Optional<Score>.empty();

      // Act
      final first = Score.higherOf(present, missing);
      final second = Score.higherOf(missing, present);

      // Assert
      expect(first, present);
      expect(second, present);
    });

    test('should_answer_empty_when_both_scores_are_missing', () {
      // Arrange
      const missing = Optional<Score>.empty();

      // Act
      final higher = Score.higherOf(missing, missing);

      // Assert
      expect(higher, missing);
    });
  });

  group('GameId and LevelId', () {
    test('should_be_equal_when_game_ids_have_the_same_value', () {
      // Arrange
      const first = GameId('hexa-x');
      const second = GameId('hexa-x');

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
      expect(first == const GameId('hexa-y'), isFalse);
      expect(first.toString(), 'GameId(hexa-x)');
    });

    test('should_be_equal_when_level_ids_have_the_same_value', () {
      // Arrange
      const first = LevelId('7');
      const second = LevelId('7');

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
      expect(first == const LevelId('8'), isFalse);
      expect(first.toString(), 'LevelId(7)');
    });
  });

  group('RejectionReason', () {
    test('should_be_equal_when_codes_match', () {
      // Arrange
      const first = RejectionReason('nothing-moved');
      const second = RejectionReason('nothing-moved');

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
      expect(first == const RejectionReason('other'), isFalse);
      expect(first.toString(), 'RejectionReason(nothing-moved)');
    });
  });

  group('events', () {
    test('should_name_the_event_game_over_when_a_game_ends', () {
      // Arrange
      const event = GameOver(GameOutcome.defeat);

      // Act
      final name = event.name();

      // Assert
      expect(name, 'game-over');
      expect(event.outcome, GameOutcome.defeat);
    });

    test('should_name_the_event_move_rejected_when_rules_reject', () {
      // Arrange
      const reason = RejectionReason('nothing-moved');
      const event = MoveWasRejected(reason);

      // Act
      final name = event.name();

      // Assert
      expect(name, 'move-rejected');
      expect(event.reason, reason);
    });
  });
}
