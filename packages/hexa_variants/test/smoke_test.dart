import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

void main() {
  test('should_score_513_when_two_lines_clear_on_a_streak', () {
    // Arrange: the worked example of the LinesScoring documentation.
    final board = HexBoard<TileColor>.empty(HexagonShape(4));
    final before = LinesState(board, const [], streak: 1);
    final after = LinesState(board, const [], streak: 2);
    final events = <GameEvent>[
      const PiecePlaced(3),
      LineCleared([
        HexLine(HexAxis.q, const [HexCoord.origin]),
        HexLine(HexAxis.r, const [HexCoord.origin]),
      ], 17),
    ];
    const stats = PlayStats(moves: 2, elapsed: Duration.zero);

    // Act
    final score = const LinesScoring().score(before, after, events, stats);

    // Assert
    expect(score, const Score(513));
  });
}
