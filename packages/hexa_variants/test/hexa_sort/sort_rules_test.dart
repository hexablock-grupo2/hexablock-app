import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/support.dart';

void main() {
  final shape = HexagonShape(2);
  const red = TileColor.red;
  const blue = TileColor.blue;
  const green = TileColor.green;

  ColorStack stack(List<TileColor> chips) => ColorStack(chips);

  /// Rules whose offered stacks come from [offers], in order.
  SortRules rulesOffering(List<ColorStack> offers, {int goals = 1}) =>
      SortRules(shape: shape, goals: goals, stacks: FixedPieceSource(offers));

  /// A state with [stacks] on the board and [next] offered.
  SortState stateWith(
    Map<HexCoord, ColorStack> stacks,
    ColorStack next, {
    int goalsDone = 0,
    int goalsTarget = 1,
  }) => SortState(
    boardWith(shape, stacks),
    next: next,
    goalsDone: goalsDone,
    goalsTarget: goalsTarget,
  );

  ResolvedTurn<SortState> place(
    SortRules rules,
    SortState state,
    HexCoord at,
  ) => accepted(rules.playTurn(state, PlaceStack(at), Duration.zero));

  /// Whether no two neighbouring stacks show the same colour on top.
  bool isStable(HexBoard<ColorStack> board) {
    final stacks = cellsOf(board);
    for (final MapEntry(key: at, value: stack) in stacks.entries) {
      for (final direction in HexDirection.values) {
        final other = stacks[at.neighbor(direction)];
        if (other != null && other.topColor() == stack.topColor()) {
          return false;
        }
      }
    }
    return true;
  }

  group('initial state', () {
    test('should_start_with_empty_board_and_first_offer_when_game_begins', () {
      // Arrange
      final first = ColorStack.of(red, 3);
      final rules = rulesOffering([first, ColorStack.of(blue, 2)], goals: 4);

      // Act
      final state = rules.initialState();

      // Assert
      expect(cellsOf(state.board()), isEmpty);
      expect(state.next, first);
      expect(state.goalsDone, 0);
      expect(state.goalsTarget, 4);
    });

    test('should_fail_loudly_when_the_stack_source_runs_out', () {
      // Arrange
      final rules = rulesOffering([]);

      // Act
      void start() => rules.initialState();

      // Assert
      expect(start, throwsStateError);
    });
  });

  group('validate', () {
    test('should_reject_with_cell_not_empty_when_cell_is_taken', () {
      // Arrange
      final rules = rulesOffering([ColorStack.of(blue, 2)]);
      final state = stateWith({
        HexCoord.origin: ColorStack.of(red, 1),
      }, ColorStack.of(green, 2));

      // Act
      final result = rules.playTurn(
        state,
        const PlaceStack(HexCoord.origin),
        Duration.zero,
      );

      // Assert
      expect(rejectedBy(result), SortRules.cellNotEmpty);
      expect(SortRules.cellNotEmpty.code, 'cell-not-empty');
    });

    test('should_reject_with_cell_outside_board_when_cell_is_off_board', () {
      // Arrange
      final rules = rulesOffering([ColorStack.of(blue, 2)]);
      final state = stateWith({}, ColorStack.of(green, 2));

      // Act
      final result = rules.playTurn(
        state,
        const PlaceStack(HexCoord(3, 0)),
        Duration.zero,
      );

      // Assert
      expect(rejectedBy(result), SortRules.cellOutsideBoard);
      expect(SortRules.cellOutsideBoard.code, 'cell-outside-board');
    });
  });

  group('apply', () {
    test('should_place_offered_stack_and_offer_the_next_when_cell_is_free', () {
      // Arrange
      final offered = stack([blue, red]);
      final following = ColorStack.of(green, 3);
      final rules = rulesOffering([following]);
      final state = stateWith({}, offered);

      // Act
      final turn = place(rules, state, const HexCoord(1, 0));

      // Assert
      expect(cellsOf(turn.state.board()), {const HexCoord(1, 0): offered});
      expect(turn.state.next, following);
      expect(namesOf(turn.events), ['stack-placed']);
      expect(turn.outcome, GameOutcome.inProgress);
    });

    test('should_raise_stack_placed_with_the_cell_when_stack_is_placed', () {
      // Arrange
      final rules = rulesOffering([ColorStack.of(green, 2)]);
      final state = stateWith({}, stack([blue, red]));

      // Act
      final turn = place(rules, state, const HexCoord(1, 0));

      // Assert
      final placed = turn.events.whereType<StackPlaced>().single;
      expect(placed.at, const HexCoord(1, 0));
      expect(placed.name(), 'stack-placed');
    });

    test('should_raise_stack_placed_first_when_placement_sets_off_a_merge', () {
      // Arrange
      final rules = rulesOffering([ColorStack.of(green, 2)]);
      final state = stateWith({
        HexCoord.origin: stack([blue, red]),
      }, ColorStack.of(red, 2));

      // Act
      final turn = place(rules, state, const HexCoord(1, 0));

      // Assert
      expect(namesOf(turn.events), ['stack-placed', 'stack-merged']);
    });

    test('should_not_raise_stack_placed_when_move_is_rejected', () {
      // Arrange
      final rules = rulesOffering([ColorStack.of(blue, 2)]);
      final state = stateWith({
        HexCoord.origin: ColorStack.of(red, 1),
      }, ColorStack.of(green, 2));

      // Act
      final result = rules.playTurn(
        state,
        const PlaceStack(HexCoord.origin),
        Duration.zero,
      );

      // Assert: a rejection is a failure with a reason and no events
      expect(rejectedBy(result), SortRules.cellNotEmpty);
    });

    test(
      'should_not_move_chips_when_neighbours_show_different_colours_on_top',
      () {
        // Arrange: both stacks hold red and blue, but not the same on top
        final rules = rulesOffering([ColorStack.of(green, 2)]);
        final neighbour = stack([red, blue]);
        final state = stateWith({
          const HexCoord(1, 0): neighbour,
        }, stack([blue, red]));

        // Act
        final turn = place(rules, state, HexCoord.origin);

        // Assert
        expect(namesOf(turn.events), ['stack-placed']);
        expect(
          turn.state.board().cellAt(const HexCoord(1, 0)),
          Optional.of(neighbour),
        );
      },
    );
  });

  group('cascade', () {
    test('should_move_top_chips_towards_stack_with_most_of_that_colour_when_neighbours_match', () {
      // Arrange: the placed stack has two reds on top, its neighbour one
      final rules = rulesOffering([ColorStack.of(green, 2)]);
      final state = stateWith({
        HexCoord.origin: stack([blue, red]),
      }, ColorStack.of(red, 2));

      // Act
      final turn = place(rules, state, const HexCoord(1, 0));

      // Assert
      expect(cellsOf(turn.state.board()), {
        HexCoord.origin: stack([blue]),
        const HexCoord(1, 0): ColorStack.of(red, 3),
      });
      final merged = turn.events.whereType<StackMerged>().single;
      expect(merged.from, HexCoord.origin);
      expect(merged.into, const HexCoord(1, 0));
      expect(merged.color, red);
      expect(merged.count, 1);
    });

    test(
      'should_move_chips_out_of_the_placed_stack_when_it_has_fewer_on_top',
      () {
        // Arrange
        final rules = rulesOffering([ColorStack.of(green, 2)]);
        final state = stateWith({
          HexCoord.origin: ColorStack.of(red, 3),
        }, stack([blue, red]));

        // Act
        final turn = place(rules, state, const HexCoord(1, 0));

        // Assert
        expect(cellsOf(turn.state.board()), {
          HexCoord.origin: ColorStack.of(red, 4),
          const HexCoord(1, 0): stack([blue]),
        });
      },
    );

    test(
      'should_move_every_chip_of_the_run_when_the_giver_has_several_on_top',
      () {
        // Arrange: three reds on top of a blue move together
        final rules = rulesOffering([ColorStack.of(green, 2)]);
        final state = stateWith({
          HexCoord.origin: ColorStack.of(red, 4),
        }, stack([blue, red, red, red]));

        // Act
        final turn = place(rules, state, const HexCoord(1, 0));

        // Assert
        expect(cellsOf(turn.state.board()), {
          HexCoord.origin: ColorStack.of(red, 7),
          const HexCoord(1, 0): stack([blue]),
        });
        expect(turn.events.whereType<StackMerged>().single.count, 3);
      },
    );

    // Two stacks with the same chips on top: the chips go to the cell that
    // comes first by (q, r), and the other one is left empty.
    final ties = <String, (HexCoord existing, HexCoord placed, HexCoord into)>{
      'the_placed_stack_has_the_smaller_q': (
        const HexCoord(1, 0),
        const HexCoord(0, 0),
        const HexCoord(0, 0),
      ),
      'the_existing_stack_has_the_smaller_q': (
        const HexCoord(0, 0),
        const HexCoord(1, 0),
        const HexCoord(0, 0),
      ),
      'the_placed_stack_has_the_smaller_r': (
        const HexCoord(0, 1),
        const HexCoord(0, 0),
        const HexCoord(0, 0),
      ),
      'the_existing_stack_has_the_smaller_r': (
        const HexCoord(0, 0),
        const HexCoord(0, 1),
        const HexCoord(0, 0),
      ),
      'the_smaller_q_has_the_larger_r': (
        const HexCoord(0, 0),
        const HexCoord(-1, 1),
        const HexCoord(-1, 1),
      ),
    };

    for (final MapEntry(key: situation, value: cells) in ties.entries) {
      test('should_break_tie_by_q_then_r_when_$situation', () {
        // Arrange
        final (existing, placed, into) = cells;
        final rules = rulesOffering([ColorStack.of(green, 2)]);
        final state = stateWith({
          existing: ColorStack.of(red, 2),
        }, ColorStack.of(red, 2));

        // Act
        final turn = place(rules, state, placed);

        // Assert
        final from = into == existing ? placed : existing;
        expect(cellsOf(turn.state.board()), {into: ColorStack.of(red, 4)});
        final merged = turn.events.whereType<StackMerged>().single;
        expect(merged.into, into);
        expect(merged.from, from);
      });
    }

    test('should_repeat_cascade_until_nothing_changes_when_a_transfer_uncovers_a_match', () {
      // Arrange: the placed stack gives its red to the stack on its right,
      // which uncovers a blue, which then joins the blue on its left
      final rules = rulesOffering([ColorStack.of(green, 2)]);
      final state = stateWith({
        const HexCoord(-1, 0): stack([green, blue]),
        const HexCoord(1, 0): ColorStack.of(red, 2),
      }, stack([blue, red]));

      // Act
      final turn = place(rules, state, HexCoord.origin);

      // Assert
      expect(cellsOf(turn.state.board()), {
        const HexCoord(-1, 0): stack([green, blue, blue]),
        const HexCoord(1, 0): ColorStack.of(red, 3),
      });
      expect(turn.events.whereType<StackMerged>().map((e) => e.color), [
        red,
        blue,
      ]);
      expect(isStable(turn.state.board()), isTrue);
    });

    test('should_move_chips_between_the_pair_with_the_longest_run_first_when_several_match', () {
      // Arrange: red 1 meets red 1 on the left; red 1 meets red 3 on the right
      final rules = rulesOffering([ColorStack.of(green, 2)]);
      final state = stateWith({
        const HexCoord(-1, 0): stack([blue, red]),
        const HexCoord(1, 0): ColorStack.of(red, 3),
      }, stack([green, red]));

      // Act
      final turn = place(rules, state, HexCoord.origin);

      // Assert: the 3-run is the best receiver, so it takes the first chip
      final first = turn.events.whereType<StackMerged>().first;
      expect(first.into, const HexCoord(1, 0));
      expect(isStable(turn.state.board()), isTrue);
    });

    test('should_remove_ten_chips_and_meet_a_goal_when_stack_gathers_ten', () {
      // Arrange: eight reds on a blue, and two reds arrive
      final rules = rulesOffering([ColorStack.of(green, 2)]);
      final state = stateWith(
        {
          const HexCoord(1, 0): stack([blue, ...List.filled(8, red)]),
        },
        ColorStack.of(red, 2),
        goalsTarget: 3,
      );

      // Act
      final turn = place(rules, state, HexCoord.origin);

      // Assert
      expect(cellsOf(turn.state.board()), {
        const HexCoord(1, 0): stack([blue]),
      });
      expect(turn.state.goalsDone, 1);
      final completed = turn.events.whereType<StackCompleted>().single;
      expect(completed.at, const HexCoord(1, 0));
      expect(completed.color, red);
      expect(namesOf(turn.events), [
        'stack-placed',
        'stack-merged',
        'stack-completed',
      ]);
    });

    test(
      'should_keep_the_chips_above_ten_when_a_stack_gathers_more_than_ten',
      () {
        // Arrange: eight reds and three more make eleven
        final rules = rulesOffering([ColorStack.of(green, 2)]);
        final state = stateWith(
          {const HexCoord(1, 0): ColorStack.of(red, 8)},
          ColorStack.of(red, 3),
          goalsTarget: 3,
        );

        // Act
        final turn = place(rules, state, HexCoord.origin);

        // Assert
        expect(cellsOf(turn.state.board()), {
          const HexCoord(1, 0): ColorStack.of(red, 1),
        });
        expect(turn.state.goalsDone, 1);
      },
    );

    test(
      'should_keep_the_goal_count_when_a_later_turn_completes_another_stack',
      () {
        // Arrange: one goal was already met
        final rules = rulesOffering([ColorStack.of(green, 2)]);
        final state = stateWith(
          {const HexCoord(1, 0): ColorStack.of(red, 9)},
          ColorStack.of(red, 2),
          goalsDone: 1,
          goalsTarget: 3,
        );

        // Act
        final turn = place(rules, state, HexCoord.origin);

        // Assert
        expect(turn.state.goalsDone, 2);
        expect(turn.state.goalsTarget, 3);
      },
    );
  });

  group('evaluate', () {
    test('should_win_when_goals_are_met', () {
      // Arrange
      final rules = rulesOffering([ColorStack.of(green, 2)]);
      final state = stateWith({
        const HexCoord(1, 0): ColorStack.of(red, 8),
      }, ColorStack.of(red, 2));

      // Act
      final turn = place(rules, state, HexCoord.origin);

      // Assert
      expect(turn.outcome, GameOutcome.victory);
    });

    test(
      'should_stay_in_progress_when_goals_are_not_met_and_board_has_room',
      () {
        // Arrange: one of two goals is met
        final rules = rulesOffering([ColorStack.of(green, 2)]);
        final state = stateWith(
          {const HexCoord(1, 0): ColorStack.of(red, 8)},
          ColorStack.of(red, 2),
          goalsTarget: 2,
        );

        // Act
        final turn = place(rules, state, HexCoord.origin);

        // Assert
        expect(turn.outcome, GameOutcome.inProgress);
      },
    );

    group('on a board of seven cells', () {
      final tiny = HexagonShape(1);

      // The ring alternates red and blue, so no two neighbours match, and the
      // centre is the only free cell.
      final ring = {
        const HexCoord(1, 0): ColorStack.of(red, 1),
        const HexCoord(0, 1): ColorStack.of(blue, 1),
        const HexCoord(-1, 1): ColorStack.of(red, 1),
        const HexCoord(-1, 0): ColorStack.of(blue, 1),
        const HexCoord(0, -1): ColorStack.of(red, 1),
        const HexCoord(1, -1): ColorStack.of(blue, 1),
      };

      ResolvedTurn<SortState> fillCentre(Map<HexCoord, ColorStack> stacks) =>
          accepted(
            SortRules(
              shape: tiny,
              goals: 1,
              stacks: FixedPieceSource([ColorStack.of(green, 2)]),
            ).playTurn(
              SortState(
                boardWith(tiny, stacks),
                next: ColorStack.of(green, 3),
                goalsDone: 0,
                goalsTarget: 1,
              ),
              const PlaceStack(HexCoord.origin),
              Duration.zero,
            ),
          );

      test('should_lose_when_board_is_full', () {
        // Arrange
        final stacks = ring;

        // Act
        final turn = fillCentre(stacks);

        // Assert
        expect(cellsOf(turn.state.board()), hasLength(7));
        expect(turn.outcome, GameOutcome.defeat);
      });

      test('should_stay_in_progress_when_one_cell_is_still_free', () {
        // Arrange
        final stacks = {...ring}..remove(const HexCoord(1, -1));

        // Act
        final turn = fillCentre(stacks);

        // Assert
        expect(cellsOf(turn.state.board()), hasLength(6));
        expect(turn.outcome, GameOutcome.inProgress);
      });
    });
  });
}
