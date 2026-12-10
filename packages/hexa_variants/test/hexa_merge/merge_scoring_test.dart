import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/support.dart';

void main() {
  final shape = HexagonShape(2);
  final emptyState = MergeState(HexBoard<NumberTile>.empty(shape));
  const stats = PlayStats(moves: 1, elapsed: Duration.zero);

  Score scoreOf(List<GameEvent> events) =>
      const MergeScoring().score(emptyState, emptyState, events, stats);

  group('MergeScoring', () {
    // APP-04 merge_scoring #01
    test('should_score_sum_of_merged_values_when_tiles_merge', () {
      // Arrange: two 8s merged into a 16, and two 2s into a 4
      final events = [
        const TileMerged(HexCoord(2, 0), 16),
        const TileMerged(HexCoord(1, 1), 4),
      ];

      // Act
      final score = scoreOf(events);

      // Assert
      expect(score, const Score(20));
    });

    // APP-04 merge_scoring #02
    test('should_score_zero_when_nothing_merges', () {
      // Arrange
      final events = [const TileSpawned(HexCoord(0, 0), 2)];

      // Act
      final score = scoreOf(events);

      // Assert
      expect(score, Score.zero);
    });

    // APP-04 merge_scoring #03
    test('should_ignore_other_events_when_tiles_merge', () {
      // Arrange
      final events = [
        const TileMerged(HexCoord(2, 0), 4),
        const TileSpawned(HexCoord(0, 0), 4),
        const GameOver(GameOutcome.defeat),
      ];

      // Act
      final score = scoreOf(events);

      // Assert
      expect(score, const Score(4));
    });

    // APP-04 merge_scoring #04
    test(
      'should_score_the_merge_of_the_turn_when_playing_through_the_engine',
      () {
        // Arrange: a row with 2, 2 and 4, slid east
        final rules = MergeRules(
          shape: shape,
          spawns: FixedPieceSource([NumberTile(2)]),
          random: const FirstChoiceRandom(),
        );
        final engine = GameEngine(rules, const MergeScoring());
        final start = inProgress(
          MergeState(
            boardWith(shape, {
              const HexCoord(-2, 0): NumberTile(2),
              const HexCoord(-1, 0): NumberTile(2),
              const HexCoord(0, 0): NumberTile(4),
            }),
          ),
        );

        // Act
        final turn = played(
          engine.play(start, const Slide(HexDirection.east), Duration.zero),
        );

        // Assert: 2 + 2 merge into a 4 (4 points); the 4 beside it stays
        expect(turn.snapshot.score, const Score(4));
        expect(turn.snapshot.moves, 1);
      },
    );
  });
}
