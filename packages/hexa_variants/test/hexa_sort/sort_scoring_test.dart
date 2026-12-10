import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/support.dart';

void main() {
  final shape = HexagonShape(2);
  const red = TileColor.red;
  const blue = TileColor.blue;
  const stats = PlayStats(moves: 1, elapsed: Duration.zero);

  final emptyState = SortState(
    HexBoard<ColorStack>.empty(shape),
    next: ColorStack.of(red, 2),
    goalsDone: 0,
    goalsTarget: 1,
  );

  Score scoreOf(
    List<GameEvent> events, {
    SortScoring scoring = const SortScoring(),
  }) => scoring.score(emptyState, emptyState, events, stats);

  group('SortScoring', () {
    test('should_score_one_per_moved_chip_and_fifty_per_completed_stack_when_a_turn_has_both', () {
      // Arrange: the example of the class: 3 + 4 + 50 = 57
      final events = [
        const StackMerged(HexCoord(0, 0), HexCoord(1, 0), red, 3),
        const StackMerged(HexCoord(1, 0), HexCoord(1, -1), red, 4),
        const StackCompleted(HexCoord(1, -1), red),
      ];

      // Act
      final points = scoreOf(events);

      // Assert
      expect(points, const Score(57));
    });

    test('should_score_zero_when_nothing_moves', () {
      // Arrange
      const events = <GameEvent>[];

      // Act
      final points = scoreOf(events);

      // Assert
      expect(points, Score.zero);
    });

    test('should_score_zero_when_a_stack_is_only_placed', () {
      // Arrange
      final events = [const StackPlaced(HexCoord(1, 0))];

      // Act
      final points = scoreOf(events);

      // Assert
      expect(points, Score.zero);
    });

    test(
      'should_score_each_completed_stack_when_several_complete_in_one_turn',
      () {
        // Arrange
        final events = [
          const StackCompleted(HexCoord(0, 0), red),
          const StackCompleted(HexCoord(1, 0), blue),
        ];

        // Act
        final points = scoreOf(events);

        // Assert
        expect(points, const Score(100));
      },
    );

    test('should_use_configured_points_when_policy_is_built_with_them', () {
      // Arrange
      const scoring = SortScoring(pointsPerChip: 2, pointsPerStack: 100);
      final events = [
        const StackMerged(HexCoord(0, 0), HexCoord(1, 0), red, 2),
        const StackCompleted(HexCoord(1, 0), red),
      ];

      // Act
      final points = scoreOf(events, scoring: scoring);

      // Assert
      expect(points, const Score(2 * 2 + 100));
    });

    test('should_score_the_turn_when_playing_through_the_engine', () {
      // Arrange: eight reds and two more arrive, which completes a stack
      final rules = SortRules(
        shape: shape,
        goals: 2,
        stacks: FixedPieceSource([ColorStack.of(blue, 2)]),
      );
      final engine = GameEngine(rules, const SortScoring());
      final start = inProgress(
        SortState(
          boardWith(shape, {const HexCoord(1, 0): ColorStack.of(red, 8)}),
          next: ColorStack.of(red, 2),
          goalsDone: 0,
          goalsTarget: 2,
        ),
      );

      // Act
      final turn = played(
        engine.play(start, const PlaceStack(HexCoord.origin), Duration.zero),
      );

      // Assert: 2 chips move, and one stack is completed
      expect(turn.snapshot.score, const Score(2 + 50));
    });

    test('should_add_the_score_of_each_turn_when_several_turns_are_played', () {
      // Arrange
      final rules = SortRules(
        shape: shape,
        goals: 5,
        stacks: FixedPieceSource([
          ColorStack.of(blue, 2),
          ColorStack.of(blue, 2),
        ]),
      );
      final engine = GameEngine(rules, const SortScoring());
      final start = inProgress(
        SortState(
          boardWith(shape, {const HexCoord(1, 0): ColorStack.of(red, 1)}),
          next: ColorStack.of(red, 2),
          goalsDone: 0,
          goalsTarget: 5,
        ),
      );

      // Act
      final first = played(
        engine.play(start, const PlaceStack(HexCoord.origin), Duration.zero),
      );
      final second = played(
        engine.play(
          first.snapshot,
          const PlaceStack(HexCoord(-2, 0)),
          Duration.zero,
        ),
      );

      // Assert: the first turn moves one chip, the second moves none
      expect(first.snapshot.score, const Score(1));
      expect(second.snapshot.score, const Score(1));
    });
  });
}
