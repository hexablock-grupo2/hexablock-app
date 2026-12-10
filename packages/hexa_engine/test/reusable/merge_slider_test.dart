import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/board_helpers.dart';
import '../support/drop.dart';

void main() {
  const slider = MergeSlider<Drop>();

  HexBoard<Drop> boardOf(Map<HexCoord, Drop> cells) => boardWith(2, cells);

  group('MergeSlider', () {
    test('should_merge_equal_neighbours_when_slid_together', () {
      // Arrange
      final board = boardOf({
        const HexCoord(-2, 0): const Drop(2),
        const HexCoord(-1, 0): const Drop(2),
      });

      // Act
      final outcome = slider.slide(board, HexDirection.east);

      // Assert
      expect(contentsOf(outcome.board), {const HexCoord(2, 0): const Drop(4)});
      expect(outcome.merges, hasLength(1));
      expect(outcome.merges.single.at, const HexCoord(2, 0));
      expect(outcome.merges.single.cell, const Drop(4));
      expect(outcome.changed, isTrue);
    });

    test('should_merge_pair_closest_to_edge_first_when_sliding', () {
      // Arrange
      final board = boardOf({
        const HexCoord(-2, 0): const Drop(2),
        const HexCoord(-1, 0): const Drop(2),
        const HexCoord(0, 0): const Drop(2),
      });

      // Act
      final outcome = slider.slide(board, HexDirection.east);

      // Assert
      expect(contentsOf(outcome.board), {
        const HexCoord(2, 0): const Drop(4),
        const HexCoord(1, 0): const Drop(2),
      });
    });

    test(
      'should_merge_each_cell_at_most_once_when_three_equal_cells_line_up',
      () {
        // Arrange
        final board = boardOf({
          const HexCoord(-2, 0): const Drop(4),
          const HexCoord(-1, 0): const Drop(2),
          const HexCoord(0, 0): const Drop(2),
        });

        // Act
        final outcome = slider.slide(board, HexDirection.east);

        // Assert
        expect(contentsOf(outcome.board), {
          const HexCoord(2, 0): const Drop(4),
          const HexCoord(1, 0): const Drop(4),
        });
        expect(outcome.merges, hasLength(1));
      },
    );

    test('should_merge_two_pairs_when_four_equal_cells_line_up', () {
      // Arrange
      final board = boardOf({
        const HexCoord(-2, 0): const Drop(2),
        const HexCoord(-1, 0): const Drop(2),
        const HexCoord(0, 0): const Drop(2),
        const HexCoord(1, 0): const Drop(2),
      });

      // Act
      final outcome = slider.slide(board, HexDirection.east);

      // Assert
      expect(contentsOf(outcome.board), {
        const HexCoord(2, 0): const Drop(4),
        const HexCoord(1, 0): const Drop(4),
      });
      expect(outcome.merges, hasLength(2));
    });

    test('should_merge_across_a_gap_when_equal_cells_are_not_adjacent', () {
      // Arrange
      final board = boardOf({
        const HexCoord(-2, 0): const Drop(2),
        const HexCoord(0, 0): const Drop(2),
      });

      // Act
      final outcome = slider.slide(board, HexDirection.east);

      // Assert
      expect(contentsOf(outcome.board), {const HexCoord(2, 0): const Drop(4)});
    });

    test('should_not_merge_when_neighbours_are_different', () {
      // Arrange
      final board = boardOf({
        const HexCoord(-1, 0): const Drop(4),
        const HexCoord(0, 0): const Drop(2),
      });

      // Act
      final outcome = slider.slide(board, HexDirection.east);

      // Assert
      expect(contentsOf(outcome.board), {
        const HexCoord(2, 0): const Drop(2),
        const HexCoord(1, 0): const Drop(4),
      });
      expect(outcome.merges, isEmpty);
      expect(outcome.changed, isTrue);
    });

    test('should_move_cells_to_the_edge_when_nothing_merges', () {
      // Arrange
      final board = boardOf({const HexCoord(-2, 0): const Drop(2)});

      // Act
      final outcome = slider.slide(board, HexDirection.east);

      // Assert
      expect(contentsOf(outcome.board), {const HexCoord(2, 0): const Drop(2)});
      expect(outcome.merges, isEmpty);
      expect(outcome.changed, isTrue);
    });

    test('should_report_no_change_when_nothing_can_move', () {
      // Arrange
      final board = boardOf({
        const HexCoord(2, 0): const Drop(2),
        const HexCoord(1, 0): const Drop(4),
      });

      // Act
      final outcome = slider.slide(board, HexDirection.east);

      // Assert
      expect(outcome.changed, isFalse);
      expect(contentsOf(outcome.board), contentsOf(board));
      expect(outcome.merges, isEmpty);
    });

    test('should_report_no_change_when_the_board_is_empty', () {
      // Arrange
      final board = boardOf({});

      // Act
      final outcome = slider.slide(board, HexDirection.west);

      // Assert
      expect(outcome.changed, isFalse);
      expect(contentsOf(outcome.board), isEmpty);
    });

    test(
      'should_report_no_change_when_the_board_is_full_and_nothing_merges',
      () {
        // Arrange
        final cells = {
          for (final (index, at) in HexagonShape(2).cells.indexed)
            at: Drop(index + 1),
        };
        final board = boardOf(cells);

        for (final direction in HexDirection.values) {
          // Act
          final outcome = slider.slide(board, direction);

          // Assert
          expect(outcome.changed, isFalse, reason: '$direction');
          expect(contentsOf(outcome.board), cells, reason: '$direction');
        }
      },
    );

    test('should_report_change_when_a_merge_does_not_move_any_cell_away', () {
      // Arrange
      final board = boardOf({
        const HexCoord(2, 0): const Drop(2),
        const HexCoord(1, 0): const Drop(2),
      });

      // Act
      final outcome = slider.slide(board, HexDirection.east);

      // Assert
      expect(outcome.changed, isTrue);
      expect(contentsOf(outcome.board), {const HexCoord(2, 0): const Drop(4)});
    });

    test(
      'should_slide_towards_the_matching_corner_when_a_single_cell_moves',
      () {
        // Arrange
        final board = boardOf({HexCoord.origin: const Drop(1)});
        final expected = {
          HexDirection.east: const HexCoord(2, 0),
          HexDirection.west: const HexCoord(-2, 0),
          HexDirection.southEast: const HexCoord(0, 2),
          HexDirection.northWest: const HexCoord(0, -2),
          HexDirection.northEast: const HexCoord(2, -2),
          HexDirection.southWest: const HexCoord(-2, 2),
        };

        for (final MapEntry(key: direction, value: corner)
            in expected.entries) {
          // Act
          final outcome = slider.slide(board, direction);

          // Assert
          expect(contentsOf(outcome.board), {
            corner: const Drop(1),
          }, reason: '$direction');
        }
      },
    );

    test('should_merge_towards_the_west_edge_when_sliding_west', () {
      // Arrange
      final board = boardOf({
        const HexCoord(0, 0): const Drop(2),
        const HexCoord(1, 0): const Drop(2),
        const HexCoord(2, 0): const Drop(2),
      });

      // Act
      final outcome = slider.slide(board, HexDirection.west);

      // Assert
      expect(contentsOf(outcome.board), {
        const HexCoord(-2, 0): const Drop(4),
        const HexCoord(-1, 0): const Drop(2),
      });
    });

    test('should_merge_along_q_when_sliding_south_east', () {
      // Arrange
      final board = boardOf({
        const HexCoord(0, -1): const Drop(2),
        const HexCoord(0, 0): const Drop(2),
      });

      // Act
      final outcome = slider.slide(board, HexDirection.southEast);

      // Assert
      expect(contentsOf(outcome.board), {const HexCoord(0, 2): const Drop(4)});
      expect(outcome.merges.single.at, const HexCoord(0, 2));
    });

    test('should_merge_along_s_when_sliding_north_east', () {
      // Arrange
      final board = boardOf({
        const HexCoord(-1, 1): const Drop(2),
        const HexCoord(0, 0): const Drop(2),
      });

      // Act
      final outcome = slider.slide(board, HexDirection.northEast);

      // Assert
      expect(contentsOf(outcome.board), {const HexCoord(2, -2): const Drop(4)});
    });

    test(
      'should_slide_every_line_independently_when_several_lines_hold_cells',
      () {
        // Arrange
        final board = boardOf({
          const HexCoord(-2, 0): const Drop(2),
          const HexCoord(-1, 0): const Drop(2),
          const HexCoord(-2, 1): const Drop(8),
          const HexCoord(-2, 2): const Drop(1),
          const HexCoord(0, 2): const Drop(1),
        });

        // Act
        final outcome = slider.slide(board, HexDirection.east);

        // Assert
        expect(contentsOf(outcome.board), {
          const HexCoord(2, 0): const Drop(4),
          const HexCoord(1, 1): const Drop(8),
          const HexCoord(0, 2): const Drop(2),
        });
        expect(outcome.merges, hasLength(2));
      },
    );

    test('should_keep_the_original_board_unchanged_when_sliding', () {
      // Arrange
      final cells = {
        const HexCoord(-2, 0): const Drop(2),
        const HexCoord(-1, 0): const Drop(2),
      };
      final board = boardOf(cells);

      // Act
      final outcome = slider.slide(board, HexDirection.east);

      // Assert
      expect(outcome.changed, isTrue);
      expect(contentsOf(board), cells);
    });

    test('should_not_allow_changing_the_merges_when_they_are_exposed', () {
      // Arrange
      final outcome = slider.slide(
        boardOf({
          const HexCoord(-2, 0): const Drop(2),
          const HexCoord(-1, 0): const Drop(2),
        }),
        HexDirection.east,
      );

      // Act
      void act() => outcome.merges.clear();

      // Assert
      expect(act, throwsUnsupportedError);
    });
  });
}
