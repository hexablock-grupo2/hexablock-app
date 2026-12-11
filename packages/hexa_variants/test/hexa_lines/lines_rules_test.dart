import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/support.dart';

void main() {
  final shape = HexagonShape(2);
  final single = Piece(const [HexCoord.origin]);
  final domino = Piece(const [HexCoord.origin, HexCoord(1, 0)]);

  ColoredPiece cell([TileColor color = TileColor.blue]) =>
      ColoredPiece(single, color);

  /// Rules whose tray refills come from [refills], in order.
  LinesRules rulesRefillingWith([List<ColoredPiece> refills = const []]) =>
      LinesRules(shape: shape, pieces: FixedPieceSource(refills));

  LinesState stateWith(
    Map<HexCoord, TileColor> cells,
    List<ColoredPiece> tray, {
    int streak = 0,
  }) => LinesState(boardWith(shape, cells), tray, streak: streak);

  ResolvedTurn<LinesState> play(
    LinesRules rules,
    LinesState state,
    int trayIndex,
    HexCoord anchor,
  ) => accepted(
    rules.playTurn(state, PlacePiece(trayIndex, anchor), Duration.zero),
  );

  /// Two cells of a three-cell line are filled; the third one clears it.
  Map<HexCoord, TileColor> filled(List<HexCoord> cells) => {
    for (final at in cells) at: TileColor.red,
  };

  group('initial state', () {
    test('should_start_with_empty_board_and_full_tray_when_game_begins', () {
      // Arrange
      final pieces = [
        cell(TileColor.red),
        cell(TileColor.green),
        cell(TileColor.blue),
      ];
      final rules = rulesRefillingWith(pieces);

      // Act
      final state = rules.initialState();

      // Assert
      expect(state.tray, pieces);
      expect(cellsOf(state.board()), isEmpty);
      expect(state.streak, 0);
    });
  });

  group('validate', () {
    test('should_reject_with_no_such_piece_when_tray_slot_is_used', () {
      // Arrange
      final rules = rulesRefillingWith();
      final state = stateWith({}, [cell(), cell()]);

      // Act
      final result = rules.playTurn(
        state,
        const PlacePiece(2, HexCoord.origin),
        Duration.zero,
      );

      // Assert
      expect(rejectedBy(result), LinesRules.noSuchPiece);
      expect(LinesRules.noSuchPiece.code, 'no-such-piece');
    });

    test('should_reject_with_no_such_piece_when_tray_index_is_negative', () {
      // Arrange
      final rules = rulesRefillingWith();
      final state = stateWith({}, [cell()]);

      // Act
      final result = rules.playTurn(
        state,
        const PlacePiece(-1, HexCoord.origin),
        Duration.zero,
      );

      // Assert
      expect(rejectedBy(result), LinesRules.noSuchPiece);
    });

    test('should_reject_with_no_such_piece_when_the_piece_was_just_placed', () {
      // Arrange
      final rules = rulesRefillingWith([cell()]);
      final first = play(
        rules,
        stateWith({}, [cell(), cell()]),
        1,
        HexCoord.origin,
      );

      // Act: the tray now has one piece, so slot 1 no longer exists
      final result = rules.playTurn(
        first.state,
        const PlacePiece(1, HexCoord(1, 0)),
        Duration.zero,
      );

      // Assert
      expect(rejectedBy(result), LinesRules.noSuchPiece);
    });

    test('should_reject_with_piece_does_not_fit_when_a_cell_is_taken', () {
      // Arrange
      final rules = rulesRefillingWith();
      final state = stateWith({HexCoord.origin: TileColor.red}, [cell()]);

      // Act
      final result = rules.playTurn(
        state,
        const PlacePiece(0, HexCoord.origin),
        Duration.zero,
      );

      // Assert
      expect(rejectedBy(result), LinesRules.pieceDoesNotFit);
      expect(LinesRules.pieceDoesNotFit.code, 'piece-does-not-fit');
    });

    test(
      'should_reject_with_piece_does_not_fit_when_only_one_cell_is_taken',
      () {
        // Arrange
        final rules = rulesRefillingWith();
        final state = stateWith(
          {HexCoord.origin: TileColor.red},
          [ColoredPiece(domino, TileColor.blue)],
        );

        // Act: the domino would cover (-1, 0), free, and (0, 0), taken
        final result = rules.playTurn(
          state,
          const PlacePiece(0, HexCoord(-1, 0)),
          Duration.zero,
        );

        // Assert
        expect(rejectedBy(result), LinesRules.pieceDoesNotFit);
      },
    );

    test(
      'should_reject_with_piece_does_not_fit_when_piece_leaves_the_board',
      () {
        // Arrange
        final rules = rulesRefillingWith();
        final state = stateWith({}, [
          cell(),
          ColoredPiece(domino, TileColor.blue),
        ]);

        // Act
        final outside = rules.playTurn(
          state,
          const PlacePiece(0, HexCoord(3, 0)),
          Duration.zero,
        );
        final halfOutside = rules.playTurn(
          state,
          const PlacePiece(1, HexCoord(2, 0)),
          Duration.zero,
        );

        // Assert
        expect(rejectedBy(outside), LinesRules.pieceDoesNotFit);
        expect(rejectedBy(halfOutside), LinesRules.pieceDoesNotFit);
      },
    );
  });

  group('apply', () {
    test(
      'should_fill_cells_with_piece_colour_and_use_the_piece_when_placed',
      () {
        // Arrange
        final rules = rulesRefillingWith();
        final other = cell(TileColor.green);
        final state = stateWith({}, [
          other,
          ColoredPiece(domino, TileColor.purple),
        ]);

        // Act
        final turn = play(rules, state, 1, const HexCoord(-1, 0));

        // Assert
        expect(cellsOf(turn.state.board()), {
          const HexCoord(-1, 0): TileColor.purple,
          const HexCoord(0, 0): TileColor.purple,
        });
        expect(turn.state.tray, [other]);
        expect(namesOf(turn.events), ['piece-placed']);
        expect(turn.events.whereType<PiecePlaced>().single.cells, 2);
      },
    );

    test('should_report_its_cells_when_a_piece_is_placed', () {
      // Arrange
      final rules = rulesRefillingWith();
      final state = stateWith({}, [
        ColoredPiece(domino, TileColor.purple),
        cell(),
      ]);

      // Act
      final turn = play(rules, state, 0, const HexCoord(-1, 0));

      // Assert
      final placed = turn.events.whereType<PiecePlaced>().single;
      expect(placed.at, const [HexCoord(-1, 0), HexCoord(0, 0)]);
      expect(placed.color, const Optional.of(TileColor.purple));
    });

    test('should_report_its_cells_when_the_piece_completes_a_line', () {
      // Arrange: the row r = -2 misses the two cells of the domino
      final rules = rulesRefillingWith();
      final state = stateWith(filled(const [HexCoord(0, -2)]), [
        ColoredPiece(domino, TileColor.purple),
        cell(),
      ]);

      // Act
      final turn = play(rules, state, 0, const HexCoord(1, -2));

      // Assert: the board no longer shows them, the event does
      expect(cellsOf(turn.state.board()), isEmpty);
      final placed = turn.events.whereType<PiecePlaced>().single;
      expect(placed.at, const [HexCoord(1, -2), HexCoord(2, -2)]);
      expect(placed.color, const Optional.of(TileColor.purple));
    });
  });

  group('resolve', () {
    // Each case fills two cells of a three-cell edge line and places the third.
    final lines = <HexAxis, List<HexCoord>>{
      HexAxis.q: const [HexCoord(-2, 0), HexCoord(-2, 1), HexCoord(-2, 2)],
      HexAxis.r: const [HexCoord(0, -2), HexCoord(1, -2), HexCoord(2, -2)],
      HexAxis.s: const [HexCoord(2, 0), HexCoord(1, 1), HexCoord(0, 2)],
    };

    for (final MapEntry(key: axis, value: cells) in lines.entries) {
      test('should_clear_full_line_when_completed_on_${axis.name}', () {
        // Arrange
        final rules = rulesRefillingWith([cell(), cell(), cell()]);
        final state = stateWith(filled(cells.sublist(0, 2)), [
          cell(),
          cell(),
          cell(),
        ]);

        // Act
        final turn = play(rules, state, 0, cells[2]);

        // Assert
        final cleared = turn.events.whereType<LineCleared>().single;
        expect(cleared.lines.single.axis, axis);
        expect(cleared.lines.single.cells, unorderedEquals(cells));
        expect(cleared.clearedCells, 3);
        expect(cellsOf(turn.state.board()), isEmpty);
        expect(namesOf(turn.events), ['piece-placed', 'line-cleared']);
      });
    }

    test('should_count_shared_cell_once_when_two_lines_clear_together', () {
      // Arrange: the column q = -2 and the diagonal s = 2 meet at (-2, 0)
      final rules = rulesRefillingWith([cell(), cell(), cell()]);
      final state = stateWith(
        filled(const [
          HexCoord(-2, 1),
          HexCoord(-2, 2),
          HexCoord(-1, -1),
          HexCoord(0, -2),
        ]),
        [cell(), cell(), cell()],
      );

      // Act
      final turn = play(rules, state, 0, const HexCoord(-2, 0));

      // Assert
      final cleared = turn.events.whereType<LineCleared>().single;
      expect(cleared.lines, hasLength(2));
      expect(cleared.clearedCells, 5);
      expect(cellsOf(turn.state.board()), isEmpty);
    });

    test('should_keep_cells_outside_the_line_when_a_line_clears', () {
      // Arrange
      final rules = rulesRefillingWith([cell(), cell(), cell()]);
      final state = stateWith(
        {
          ...filled(const [HexCoord(-2, 0), HexCoord(-2, 1)]),
          const HexCoord(1, 0): TileColor.green,
        },
        [cell(), cell(), cell()],
      );

      // Act
      final turn = play(rules, state, 0, const HexCoord(-2, 2));

      // Assert
      expect(cellsOf(turn.state.board()), {
        const HexCoord(1, 0): TileColor.green,
      });
    });

    test('should_not_clear_anything_when_no_line_is_complete', () {
      // Arrange
      final rules = rulesRefillingWith();
      final state = stateWith(filled(const [HexCoord(-2, 0)]), [
        cell(),
        cell(),
      ]);

      // Act
      final turn = play(rules, state, 0, const HexCoord(-2, 1));

      // Assert
      expect(turn.events.whereType<LineCleared>(), isEmpty);
      expect(cellsOf(turn.state.board()), hasLength(2));
    });

    test('should_refill_tray_when_three_pieces_are_used', () {
      // Arrange
      final refill = [
        cell(TileColor.red),
        cell(TileColor.green),
        cell(TileColor.yellow),
      ];
      final rules = rulesRefillingWith(refill);
      final state = stateWith({}, [cell(), cell(), cell()]);

      // Act
      final first = play(rules, state, 0, HexCoord.origin);
      final second = play(rules, first.state, 0, const HexCoord(2, 0));
      final third = play(rules, second.state, 0, const HexCoord(-2, 0));

      // Assert
      expect(first.state.tray, hasLength(2));
      expect(second.state.tray, hasLength(1));
      expect(third.state.tray, refill);
    });
  });

  group('streak', () {
    // Two edge lines that do not touch: the column q = -2 and the row r = -2.
    final twoAlmostFullLines = filled(const [
      HexCoord(-2, 0),
      HexCoord(-2, 1),
      HexCoord(0, -2),
      HexCoord(1, -2),
    ]);

    test(
      'should_count_consecutive_clearing_turns_when_lines_clear_in_a_row',
      () {
        // Arrange
        final rules = rulesRefillingWith([cell(), cell(), cell()]);
        final state = stateWith(twoAlmostFullLines, [cell(), cell(), cell()]);

        // Act
        final first = play(rules, state, 0, const HexCoord(-2, 2));
        final second = play(rules, first.state, 0, const HexCoord(2, -2));

        // Assert
        expect(first.state.streak, 1);
        expect(second.state.streak, 2);
      },
    );

    test('should_reset_streak_when_a_turn_clears_nothing', () {
      // Arrange
      final rules = rulesRefillingWith([cell(), cell(), cell()]);
      final state = stateWith(twoAlmostFullLines, [cell(), cell(), cell()]);
      final cleared = play(rules, state, 0, const HexCoord(-2, 2));

      // Act
      final quiet = play(rules, cleared.state, 0, const HexCoord(2, 0));

      // Assert
      expect(cleared.state.streak, 1);
      expect(quiet.state.streak, 0);
    });
  });

  group('evaluate', () {
    // A hexagon of radius 1: the centre and six cells around it. With the
    // cells east, south-west and north-west empty, no line is full and no two
    // empty cells touch.
    final tiny = HexagonShape(1);
    final isolatedHoles = {
      const HexCoord(-1, 0): TileColor.red,
      const HexCoord(0, 1): TileColor.red,
      const HexCoord(1, -1): TileColor.red,
    };

    LinesState tinyState(List<ColoredPiece> tray) =>
        LinesState(boardWith(tiny, isolatedHoles), tray, streak: 0);

    ResolvedTurn<LinesState> fillTheCentre(List<ColoredPiece> tray) => accepted(
      LinesRules(
        shape: tiny,
        pieces: FixedPieceSource(const <ColoredPiece>[]),
      ).playTurn(
        tinyState(tray),
        const PlacePiece(0, HexCoord.origin),
        Duration.zero,
      ),
    );

    test('should_lose_when_no_tray_piece_fits_anywhere', () {
      // Arrange
      final tray = [cell(), ColoredPiece(domino, TileColor.blue)];

      // Act
      final turn = fillTheCentre(tray);

      // Assert: only isolated cells are left, and the domino needs two
      expect(turn.outcome, GameOutcome.defeat);
    });

    test('should_stay_in_progress_when_a_tray_piece_still_fits_somewhere', () {
      // Arrange
      final tray = [cell(), cell()];

      // Act
      final turn = fillTheCentre(tray);

      // Assert
      expect(turn.outcome, GameOutcome.inProgress);
    });

    test('should_stay_in_progress_when_a_piece_fits_in_a_gap_of_two_cells', () {
      // Arrange: the north-west and north-east cells stay empty, side by side
      final rules = LinesRules(
        shape: tiny,
        pieces: FixedPieceSource(const <ColoredPiece>[]),
      );
      final state = LinesState(
        boardWith(tiny, {
          const HexCoord(-1, 0): TileColor.red,
          const HexCoord(0, 1): TileColor.red,
        }),
        [cell(), ColoredPiece(domino, TileColor.blue)],
        streak: 0,
      );

      // Act
      final turn = play(rules, state, 0, HexCoord.origin);

      // Assert
      expect(turn.outcome, GameOutcome.inProgress);
    });
  });
}
