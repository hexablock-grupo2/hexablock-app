import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/support.dart';

void main() {
  final shape = HexagonShape(2);
  const stats = PlayStats(moves: 1, elapsed: Duration.zero);

  LinesState stateAfter({required int streak}) =>
      LinesState(HexBoard<TileColor>.empty(shape), const [], streak: streak);

  /// A line cleared on the column [q]; only the number of lines matters to
  /// the scoring, the cells are those of the event.
  HexLine lineAt(int q) => HexLine(HexAxis.q, [HexCoord(q, 0), HexCoord(q, 1)]);

  Score score(
    List<GameEvent> events, {
    required int streak,
    LinesScoring scoring = const LinesScoring(),
  }) => scoring.score(
    stateAfter(streak: 0),
    stateAfter(streak: streak),
    events,
    stats,
  );

  group('LinesScoring', () {
    test('should_score_placed_cells_only_when_no_line_clears', () {
      // Arrange
      final events = [const PiecePlaced(3)];

      // Act
      final points = score(events, streak: 0);

      // Assert
      expect(points, const Score(3));
    });

    test('should_not_change_the_score_when_events_carry_more', () {
      // Arrange
      const plain = PiecePlaced(2);
      const detailed = PiecePlaced(
        2,
        at: [HexCoord(0, 0), HexCoord(1, 0)],
        color: Optional.of(TileColor.red),
      );

      // Act
      final plainPoints = score([plain], streak: 0);
      final detailedPoints = score([detailed], streak: 0);

      // Assert
      expect(detailedPoints, plainPoints);
    });

    test('should_score_cleared_cells_times_ten_when_one_line_clears', () {
      // Arrange: a single cell completes a line of 5 cells
      final events = [
        const PiecePlaced(1),
        LineCleared([lineAt(0)], 5),
      ];

      // Act
      final points = score(events, streak: 1);

      // Assert
      expect(points, const Score(1 + 5 * 10));
    });

    test('should_multiply_by_combo_when_two_lines_clear_in_one_turn', () {
      // Arrange: two lines share a cell, so 5 cells are cleared in all
      final events = [
        const PiecePlaced(1),
        LineCleared([lineAt(0), lineAt(1)], 5),
      ];

      // Act
      final points = score(events, streak: 1);

      // Assert
      expect(points, const Score(1 + 5 * 10 * 2));
    });

    test(
      'should_add_one_to_the_multiplier_when_previous_turn_also_cleared',
      () {
        // Arrange: the example of the class: 3 + 17 x 10 x (2 + 1) = 513
        final events = [
          const PiecePlaced(3),
          LineCleared([lineAt(0), lineAt(1)], 17),
        ];

        // Act
        final points = score(events, streak: 2);

        // Assert
        expect(points, const Score(513));
      },
    );

    test('should_cap_streak_bonus_at_four_when_streak_continues', () {
      // Arrange
      final events = [
        const PiecePlaced(1),
        LineCleared([lineAt(0)], 3),
      ];

      // Act
      final fifth = score(events, streak: 5);
      final tenth = score(events, streak: 10);

      // Assert: the bonus stops at 4, so the multiplier is 1 + 4 = 5
      expect(fifth, const Score(1 + 3 * 10 * 5));
      expect(tenth, const Score(1 + 3 * 10 * 5));
    });

    test(
      'should_use_configured_bonus_and_cap_when_policy_is_built_with_them',
      () {
        // Arrange
        const scoring = LinesScoring(clearedCellBonus: 20, maxStreakBonus: 1);
        final events = [
          const PiecePlaced(1),
          LineCleared([lineAt(0)], 3),
        ];

        // Act
        final points = score(events, streak: 6, scoring: scoring);

        // Assert: multiplier 1 + min(5, 1) = 2
        expect(points, const Score(1 + 3 * 20 * 2));
      },
    );
  });

  group('scoring through the engine', () {
    test('should_pay_the_streak_when_two_turns_in_a_row_clear_a_line', () {
      // Arrange: two edge lines, each missing one cell, and three one-cell
      // pieces in the tray
      final rules = LinesRules(
        shape: shape,
        pieces: FixedPieceSource(const <ColoredPiece>[]),
      );
      final engine = GameEngine(rules, const LinesScoring());
      final piece = ColoredPiece(
        Piece(const [HexCoord.origin]),
        TileColor.blue,
      );
      final start = inProgress(
        LinesState(
          boardWith(shape, {
            const HexCoord(-2, 0): TileColor.red,
            const HexCoord(-2, 1): TileColor.red,
            const HexCoord(0, -2): TileColor.red,
            const HexCoord(1, -2): TileColor.red,
          }),
          [piece, piece, piece],
          streak: 0,
        ),
      );

      // Act
      final first = played(
        engine.play(start, const PlacePiece(0, HexCoord(-2, 2)), Duration.zero),
      );
      final second = played(
        engine.play(
          first.snapshot,
          const PlacePiece(0, HexCoord(2, -2)),
          Duration.zero,
        ),
      );

      // Assert: 1 + 3 x 10 x 1, then 1 + 3 x 10 x (1 + 1)
      expect(first.snapshot.score, const Score(31));
      expect(second.snapshot.score, const Score(31 + 61));
    });

    test('should_score_the_placed_cells_when_the_game_is_lost', () {
      // Arrange: the last move leaves no room for the domino of the tray
      final tiny = HexagonShape(1);
      final rules = LinesRules(
        shape: tiny,
        pieces: FixedPieceSource(const <ColoredPiece>[]),
      );
      final engine = GameEngine(rules, const LinesScoring());
      final start = inProgress(
        LinesState(
          boardWith(tiny, {
            const HexCoord(-1, 0): TileColor.red,
            const HexCoord(0, 1): TileColor.red,
            const HexCoord(1, -1): TileColor.red,
          }),
          [
            ColoredPiece(Piece(const [HexCoord.origin]), TileColor.blue),
            ColoredPiece(
              Piece(const [HexCoord.origin, HexCoord(1, 0)]),
              TileColor.blue,
            ),
          ],
          streak: 0,
        ),
      );

      // Act
      final turn = played(
        engine.play(start, const PlacePiece(0, HexCoord.origin), Duration.zero),
      );

      // Assert
      expect(turn.snapshot.outcome, GameOutcome.defeat);
      expect(turn.snapshot.score, const Score(1));
      expect(namesOf(turn.events), ['piece-placed', 'game-over']);
    });
  });
}
