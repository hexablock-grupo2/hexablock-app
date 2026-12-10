import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/fit_fixture.dart';
import '../support/support.dart';

void main() {
  final level = fitLevel();

  FitRules newRules() =>
      FitRules(level: level, pieces: FixedPieceSource(level.pieces));

  /// The first state of a game, as the engine would start it.
  FitState start() => newRules().initialState();

  ResolvedTurn<FitState> play(FitState state, FitMove move) =>
      accepted(newRules().playTurn(state, move, Duration.zero));

  RejectionReason reject(FitState state, FitMove move) =>
      rejectedBy(newRules().playTurn(state, move, Duration.zero));

  FitPiece pieceOf(FitState state, PieceId id) =>
      state.pieces.firstWhere((piece) => piece.id == id);

  const turnClockwise = RotateFitPiece(domino, RotationDirection.clockwise);
  const turnBack = RotateFitPiece(domino, RotationDirection.counterclockwise);

  group('initial state', () {
    // APP-05 fit_rules #01
    test('should_start_with_an_empty_figure_and_every_piece_off_it', () {
      // Arrange
      final rules = newRules();

      // Act
      final state = rules.initialState();

      // Assert
      expect(cellsOf(state.board()), isEmpty);
      expect(cellCount(state.board()), 5);
      expect(state.pieces, level.pieces);
      expect(state.isPlaced(triple), isFalse);
      expect(state.isPlaced(domino), isFalse);
    });
  });

  group('place', () {
    // APP-05 fit_rules #02
    test('should_place_piece_when_it_fits_inside_the_figure', () {
      // Arrange
      final state = start();

      // Act
      final turn = play(state, placeTriple);

      // Assert
      expect(cellsOf(turn.state.board()), {
        const HexCoord(0, 0): triple,
        const HexCoord(1, 0): triple,
        const HexCoord(2, 0): triple,
      });
      expect(turn.state.isPlaced(triple), isTrue);
      expect(turn.state.isPlaced(domino), isFalse);
      expect(namesOf(turn.events), ['fit-piece-placed']);
      expect(turn.events.whereType<FitPiecePlaced>().single.piece, triple);
      expect(turn.outcome, GameOutcome.inProgress);
    });

    // APP-05 fit_rules #03
    test('should_place_piece_as_it_is_turned_when_it_was_rotated_before', () {
      // Arrange
      final turned = play(start(), turnClockwise).state;

      // Act
      final turn = play(turned, const PlaceFitPiece(domino, HexCoord(1, 0)));

      // Assert: turned a step, the domino covers (1,0) and (1,1)
      expect(cellsOf(turn.state.board()), {
        const HexCoord(1, 0): domino,
        const HexCoord(1, 1): domino,
      });
    });

    // APP-05 fit_rules #04
    test('should_reject_with_piece_does_not_fit_when_piece_overlaps', () {
      // Arrange
      final state = play(start(), placeTriple).state;

      // Act
      final reason = reject(state, const PlaceFitPiece(domino, HexCoord(1, 0)));

      // Assert
      expect(reason, FitRules.pieceDoesNotFit);
      expect(FitRules.pieceDoesNotFit.code, 'piece-does-not-fit');
    });

    // APP-05 fit_rules #05
    test('should_reject_with_piece_does_not_fit_when_piece_leaves_figure', () {
      // Arrange
      final state = start();

      // Act
      final sticksOut = reject(
        state,
        const PlaceFitPiece(triple, HexCoord(1, 0)),
      );
      final outside = reject(
        state,
        const PlaceFitPiece(domino, HexCoord(5, 5)),
      );

      // Assert
      expect(sticksOut, FitRules.pieceDoesNotFit);
      expect(outside, FitRules.pieceDoesNotFit);
    });

    // APP-05 fit_rules #06
    test('should_reject_with_piece_already_placed_when_placed_twice', () {
      // Arrange
      final state = play(start(), placeDomino).state;

      // Act
      final reason = reject(state, const PlaceFitPiece(domino, HexCoord(0, 0)));

      // Assert
      expect(reason, FitRules.pieceAlreadyPlaced);
      expect(FitRules.pieceAlreadyPlaced.code, 'piece-already-placed');
    });

    // APP-05 fit_rules #07
    test(
      'should_reject_with_unknown_piece_when_the_level_has_no_such_piece',
      () {
        // Arrange
        final state = start();
        const stranger = PieceId(99);

        // Act
        final reasons = [
          reject(state, const PlaceFitPiece(stranger, HexCoord(0, 0))),
          reject(state, const RemoveFitPiece(stranger)),
          reject(
            state,
            const RotateFitPiece(stranger, RotationDirection.clockwise),
          ),
        ];

        // Assert
        expect(reasons, everyElement(FitRules.unknownPiece));
        expect(FitRules.unknownPiece.code, 'unknown-piece');
      },
    );
  });

  group('remove', () {
    // APP-05 fit_rules #08
    test('should_return_piece_to_tray_turned_as_it_was_when_removed', () {
      // Arrange: turn the domino, place it, take it off
      final turned = play(start(), turnClockwise).state;
      final placed = play(turned, const PlaceFitPiece(domino, HexCoord(1, 0)));

      // Act
      final turn = play(placed.state, const RemoveFitPiece(domino));

      // Assert
      expect(cellsOf(turn.state.board()), isEmpty);
      expect(turn.state.isPlaced(domino), isFalse);
      expect(pieceOf(turn.state, domino), pieceOf(turned, domino));
      expect(namesOf(turn.events), ['fit-piece-removed']);
      expect(turn.events.whereType<FitPieceRemoved>().single.piece, domino);
    });

    // APP-05 fit_rules #09
    test('should_free_only_the_cells_of_that_piece_when_removed', () {
      // Arrange
      final both = play(play(start(), placeTriple).state, placeDomino).state;

      // Act
      final turn = play(both, const RemoveFitPiece(domino));

      // Assert
      expect(cellsOf(turn.state.board()), {
        const HexCoord(0, 0): triple,
        const HexCoord(1, 0): triple,
        const HexCoord(2, 0): triple,
      });
    });

    // APP-05 fit_rules #10
    test('should_place_piece_again_elsewhere_when_it_was_removed', () {
      // Arrange
      final placed = play(start(), placeDomino).state;
      final removed = play(placed, const RemoveFitPiece(domino)).state;

      // Act
      final turn = play(removed, const PlaceFitPiece(domino, HexCoord(1, 0)));

      // Assert
      expect(cellsOf(turn.state.board()), {
        const HexCoord(1, 0): domino,
        const HexCoord(2, 0): domino,
      });
    });

    // APP-05 fit_rules #11
    test('should_reject_with_piece_not_placed_when_removing_a_free_piece', () {
      // Arrange
      final state = start();

      // Act
      final reason = reject(state, const RemoveFitPiece(triple));

      // Assert
      expect(reason, FitRules.pieceNotPlaced);
      expect(FitRules.pieceNotPlaced.code, 'piece-not-placed');
    });
  });

  group('rotate', () {
    // APP-05 fit_rules #12
    test('should_rotate_piece_by_sixty_degrees_when_it_is_off_the_figure', () {
      // Arrange
      final state = start();
      final original = pieceOf(state, domino);

      // Act
      final clockwise = play(state, turnClockwise);
      final counterclockwise = play(state, turnBack);

      // Assert
      expect(
        pieceOf(clockwise.state, domino).shape,
        original.shape.rotated60(1),
      );
      expect(
        pieceOf(counterclockwise.state, domino).shape,
        original.shape.rotated60(-1),
      );
      expect(pieceOf(clockwise.state, domino).shape, isNot(original.shape));
      expect(clockwise.events, isEmpty);
    });

    // APP-05 fit_rules #13
    test('should_return_to_the_original_shape_when_turned_both_ways', () {
      // Arrange
      final original = pieceOf(start(), domino);

      // Act
      final there = play(start(), turnClockwise).state;
      final back = play(there, turnBack).state;

      // Assert
      expect(pieceOf(back, domino), original);
    });

    // APP-05 fit_rules #14
    test('should_return_to_the_original_shape_when_turned_six_steps', () {
      // Arrange
      var state = start();
      final original = pieceOf(state, domino);

      // Act
      for (var i = 0; i < 6; i++) {
        state = play(state, turnClockwise).state;
      }

      // Assert
      expect(pieceOf(state, domino), original);
    });

    // APP-05 fit_rules #15
    test('should_turn_only_the_chosen_piece_when_rotating', () {
      // Arrange
      final state = start();

      // Act
      final turn = play(state, turnClockwise);

      // Assert
      expect(pieceOf(turn.state, triple), pieceOf(state, triple));
    });

    // APP-05 fit_rules #16
    test('should_reject_rotation_when_piece_is_placed', () {
      // Arrange
      final state = play(start(), placeDomino).state;

      // Act
      final reason = reject(state, turnClockwise);

      // Assert
      expect(reason, FitRules.pieceAlreadyPlaced);
    });
  });

  group('evaluate', () {
    // APP-05 fit_rules #17
    test('should_win_when_figure_is_completely_covered', () {
      // Arrange
      final state = play(start(), placeTriple).state;

      // Act
      final turn = play(state, placeDomino);

      // Assert
      expect(turn.outcome, GameOutcome.victory);
    });

    // APP-05 fit_rules #18
    test('should_stay_in_progress_when_part_of_the_figure_is_free', () {
      // Arrange
      final state = start();

      // Act
      final turn = play(state, placeTriple);

      // Assert
      expect(turn.outcome, GameOutcome.inProgress);
    });

    // APP-05 fit_rules #19
    test('should_never_lose_when_moves_run_out', () {
      // Arrange: the domino on the top row leaves no place for the triple
      final blocked = play(
        start(),
        const PlaceFitPiece(domino, HexCoord(0, 0)),
      );

      // Act
      final freed = play(blocked.state, const RemoveFitPiece(domino));

      // Assert
      expect(blocked.outcome, GameOutcome.inProgress);
      expect(freed.outcome, GameOutcome.inProgress);
      expect(reject(blocked.state, placeTriple), FitRules.pieceDoesNotFit);
    });
  });
}
