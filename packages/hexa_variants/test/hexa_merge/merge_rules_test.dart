import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/support.dart';

void main() {
  final shape = HexagonShape(2);

  /// Rules whose new tiles come from [spawns], always on the first empty
  /// cell: no randomness, so each test knows exactly what appears.
  MergeRules rulesSpawning(List<NumberTile> spawns) => MergeRules(
    shape: shape,
    spawns: FixedPieceSource(spawns),
    random: const FirstChoiceRandom(),
  );

  MergeState stateWith(Map<HexCoord, NumberTile> tiles) =>
      MergeState(boardWith(shape, tiles));

  NumberTile tile(int value) => NumberTile(value);

  /// A full board where no two neighbours are equal: three values repeat so
  /// that every step to a neighbour changes `(q - r) % 3`.
  Map<HexCoord, NumberTile> fullBoardWithoutMerges() {
    const values = [2, 4, 8];
    final tiles = <HexCoord, NumberTile>{};
    for (final at in shape.cells) {
      tiles[at] = tile(values[(at.q - at.r) % 3]);
    }
    return tiles;
  }

  group('initial state', () {
    test('should_start_with_two_tiles_when_game_begins', () {
      // Arrange
      final rules = rulesSpawning([tile(2), tile(4)]);

      // Act
      final state = rules.initialState();

      // Assert
      expect(cellsOf(state.board()), {
        const HexCoord(-2, 0): tile(2),
        const HexCoord(-2, 1): tile(4),
      });
    });
  });

  group('validate', () {
    test('should_reject_with_nothing_moves_when_slide_changes_nothing', () {
      // Arrange
      final rules = rulesSpawning([tile(2)]);
      final state = stateWith({const HexCoord(2, 0): tile(2)});

      // Act
      final result = rules.playTurn(
        state,
        const Slide(HexDirection.east),
        Duration.zero,
      );

      // Assert
      expect(rejectedBy(result), MergeRules.nothingMoves);
      expect(MergeRules.nothingMoves.code, 'nothing-moves');
    });

    test('should_reject_with_nothing_moves_when_board_is_empty', () {
      // Arrange
      final rules = rulesSpawning([tile(2)]);
      final state = stateWith({});

      // Act
      final reasons = [
        for (final direction in HexDirection.values)
          rejectedBy(rules.playTurn(state, Slide(direction), Duration.zero)),
      ];

      // Assert
      expect(reasons, everyElement(MergeRules.nothingMoves));
    });

    test('should_not_spawn_or_change_anything_when_slide_is_rejected', () {
      // Arrange
      final spawns = FixedPieceSource([tile(2)]);
      final rules = MergeRules(
        shape: shape,
        spawns: spawns,
        random: const FirstChoiceRandom(),
      );
      final state = stateWith({const HexCoord(2, 0): tile(4)});

      // Act
      final result = rules.playTurn(
        state,
        const Slide(HexDirection.east),
        Duration.zero,
      );

      // Assert
      expect(result.isSuccess, isFalse);
      expect(spawns.isExhausted(), isFalse);
      expect(cellsOf(state.board()), {const HexCoord(2, 0): tile(4)});
    });
  });

  group('slide', () {
    for (final direction in HexDirection.values) {
      test('should_slide_tile_to_the_edge_when_sliding_${direction.name}', () {
        // Arrange
        final rules = rulesSpawning([tile(2)]);
        final state = stateWith({HexCoord.origin: tile(8)});
        final edge = HexCoord(2 * direction.offset.q, 2 * direction.offset.r);

        // Act
        final turn = accepted(
          rules.playTurn(state, Slide(direction), Duration.zero),
        );

        // Assert
        final board = turn.state.board();
        expect(board.cellAt(edge), Optional.of(tile(8)));
        expect(board.isEmptyAt(HexCoord.origin), isTrue);
      });
    }

    test(
      'should_merge_two_equal_tiles_into_their_double_when_slid_together',
      () {
        // Arrange
        final rules = rulesSpawning([tile(2)]);
        final state = stateWith({
          const HexCoord(-2, 0): tile(2),
          const HexCoord(-1, 0): tile(2),
        });

        // Act
        final turn = accepted(
          rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
        );

        // Assert
        final board = turn.state.board();
        expect(board.cellAt(const HexCoord(2, 0)), Optional.of(tile(4)));
        expect(board.isEmptyAt(const HexCoord(1, 0)), isTrue);
        final merge = turn.events.whereType<TileMerged>().single;
        expect(merge.at, const HexCoord(2, 0));
        expect(merge.value, 4);
      },
    );

    test('should_not_merge_when_tiles_differ', () {
      // Arrange
      final rules = rulesSpawning([tile(2)]);
      final state = stateWith({
        const HexCoord(-1, 0): tile(2),
        const HexCoord(0, 0): tile(4),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      final board = turn.state.board();
      expect(board.cellAt(const HexCoord(2, 0)), Optional.of(tile(4)));
      expect(board.cellAt(const HexCoord(1, 0)), Optional.of(tile(2)));
      expect(turn.events.whereType<TileMerged>(), isEmpty);
    });

    test('should_merge_a_tile_at_most_once_when_three_equal_tiles_line_up', () {
      // Arrange
      final rules = rulesSpawning([tile(8)]);
      final state = stateWith({
        const HexCoord(-2, 0): tile(2),
        const HexCoord(-1, 0): tile(2),
        const HexCoord(0, 0): tile(2),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert: the pair closest to the edge merges, the last tile waits
      final board = turn.state.board();
      expect(board.cellAt(const HexCoord(2, 0)), Optional.of(tile(4)));
      expect(board.cellAt(const HexCoord(1, 0)), Optional.of(tile(2)));
      expect(turn.events.whereType<TileMerged>(), hasLength(1));
    });

    test('should_not_chain_merges_when_a_merged_tile_meets_an_equal_tile', () {
      // Arrange
      final rules = rulesSpawning([tile(8)]);
      final state = stateWith({
        const HexCoord(-2, 0): tile(2),
        const HexCoord(-1, 0): tile(2),
        const HexCoord(0, 0): tile(4),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert: 2 + 2 gives a 4, which does not join the 4 next to it
      final board = turn.state.board();
      expect(board.cellAt(const HexCoord(2, 0)), Optional.of(tile(4)));
      expect(board.cellAt(const HexCoord(1, 0)), Optional.of(tile(4)));
      expect(turn.events.whereType<TileMerged>(), hasLength(1));
    });

    test('should_merge_pairs_independently_when_four_equal_tiles_line_up', () {
      // Arrange
      final rules = rulesSpawning([tile(2)]);
      final state = stateWith({
        const HexCoord(-2, 0): tile(4),
        const HexCoord(-1, 0): tile(4),
        const HexCoord(0, 0): tile(4),
        const HexCoord(1, 0): tile(4),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      final board = turn.state.board();
      expect(board.cellAt(const HexCoord(2, 0)), Optional.of(tile(8)));
      expect(board.cellAt(const HexCoord(1, 0)), Optional.of(tile(8)));
      expect(turn.events.whereType<TileMerged>(), hasLength(2));
    });

    test('should_merge_every_line_at_once_when_several_lines_have_pairs', () {
      // Arrange
      final rules = rulesSpawning([tile(2)]);
      final state = stateWith({
        const HexCoord(-2, 0): tile(2),
        const HexCoord(-1, 0): tile(2),
        const HexCoord(-2, 1): tile(4),
        const HexCoord(-1, 1): tile(4),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      final board = turn.state.board();
      expect(board.cellAt(const HexCoord(2, 0)), Optional.of(tile(4)));
      expect(board.cellAt(const HexCoord(1, 1)), Optional.of(tile(8)));
      expect(turn.events.whereType<TileMerged>(), hasLength(2));
    });
  });

  group('resolve', () {
    test('should_spawn_one_tile_on_an_empty_cell_when_slide_changes_board', () {
      // Arrange
      final rules = rulesSpawning([tile(4)]);
      final state = stateWith({
        const HexCoord(-1, 0): tile(2),
        const HexCoord(0, 0): tile(4),
        const HexCoord(0, 1): tile(8),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      final board = turn.state.board();
      final spawned = turn.events.whereType<TileSpawned>().single;
      expect(spawned.at, const HexCoord(-2, 0));
      expect(spawned.value, 4);
      expect(board.cellAt(spawned.at), Optional.of(tile(4)));
      expect(cellsOf(board), hasLength(4));
    });

    test('should_report_merges_before_the_spawn_when_both_happen', () {
      // Arrange
      final rules = rulesSpawning([tile(2)]);
      final state = stateWith({
        const HexCoord(-2, 0): tile(2),
        const HexCoord(-1, 0): tile(2),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      expect(namesOf(turn.events), [
        'tiles-slid',
        'tile-merged',
        'tile-spawned',
      ]);
    });

    test('should_report_the_slide_first_when_a_move_is_played', () {
      // Arrange
      final rules = rulesSpawning([tile(2)]);
      final state = stateWith({
        const HexCoord(-2, 0): tile(2),
        const HexCoord(0, 0): tile(4),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      expect(turn.events.first, isA<TilesSlid>());
      final slid = turn.events.whereType<TilesSlid>().single;
      expect(
        [for (final move in slid.moves) (move.from, move.to)],
        const [
          (HexCoord(0, 0), HexCoord(2, 0)),
          (HexCoord(-2, 0), HexCoord(1, 0)),
        ],
      );
    });

    test('should_play_without_a_spawn_when_the_tile_source_has_run_out', () {
      // Arrange
      final rules = rulesSpawning([]);
      final state = stateWith({const HexCoord(-2, 0): tile(2)});

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      expect(namesOf(turn.events), ['tiles-slid']);
      expect(cellsOf(turn.state.board()), {const HexCoord(2, 0): tile(2)});
    });
  });

  group('evaluate', () {
    test('should_stay_in_progress_when_a_slide_can_still_change_the_board', () {
      // Arrange
      final rules = rulesSpawning([tile(2)]);
      final state = stateWith({const HexCoord(-2, 0): tile(2)});

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      expect(turn.outcome, GameOutcome.inProgress);
    });

    test('should_lose_when_no_slide_changes_the_board', () {
      // Arrange: the east slide merges two 4s, and the new 4 fills the last
      // cell of a board where no two neighbours are equal
      final rules = rulesSpawning([tile(4)]);
      final state = stateWith({
        ...fullBoardWithoutMerges(),
        const HexCoord(-1, 0): tile(4),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      expect(turn.outcome, GameOutcome.defeat);
      expect(cellsOf(turn.state.board()), fullBoardWithoutMerges());
    });

    test('should_stay_in_progress_when_a_2048_tile_is_made', () {
      // Arrange: the game is endless, so there is no winning tile
      final rules = rulesSpawning([tile(2)]);
      final state = stateWith({
        const HexCoord(-2, 0): tile(1024),
        const HexCoord(-1, 0): tile(1024),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      expect(
        turn.state.board().cellAt(const HexCoord(2, 0)),
        Optional.of(tile(2048)),
      );
      expect(turn.outcome, GameOutcome.inProgress);
    });

    test('should_stay_in_progress_when_a_full_board_still_has_a_merge', () {
      // Arrange: same turn, but the new tile is a 2 that equals its neighbour
      final rules = rulesSpawning([tile(2)]);
      final state = stateWith({
        ...fullBoardWithoutMerges(),
        const HexCoord(-1, 0): tile(4),
      });

      // Act
      final turn = accepted(
        rules.playTurn(state, const Slide(HexDirection.east), Duration.zero),
      );

      // Assert
      expect(turn.outcome, GameOutcome.inProgress);
    });
  });
}
