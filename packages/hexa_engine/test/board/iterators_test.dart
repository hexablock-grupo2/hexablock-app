import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/board_helpers.dart';
import '../support/fake_variant.dart';

void main() {
  HexBoard<Pebble> boardOfRadius(int radius) =>
      HexBoard.empty(HexagonShape(radius));

  group('cells', () {
    test('should_visit_every_cell_once_when_walking_cells', () {
      // Arrange
      final board = boardOfRadius(2);

      // Act
      final visited = drain(board.cells());

      // Assert
      expect(visited, hasLength(19));
      expect(visited.toSet(), HexagonShape(2).cells);
    });

    test('should_visit_cells_by_q_then_r_when_walking_cells', () {
      // Arrange
      final board = boardOfRadius(1);

      // Act
      final visited = drain(board.cells());

      // Assert
      expect(visited, [
        const HexCoord(-1, 0),
        const HexCoord(-1, 1),
        const HexCoord(0, -1),
        const HexCoord(0, 0),
        const HexCoord(0, 1),
        const HexCoord(1, -1),
        const HexCoord(1, 0),
      ]);
    });

    test('should_answer_empty_when_iterator_is_exhausted', () {
      // Arrange
      final cells = boardOfRadius(0).cells();
      drain(cells);

      // Act
      final hasNext = cells.hasNext();
      final next = cells.next();

      // Assert
      expect(hasNext, isFalse);
      expect(next, const Optional<HexCoord>.empty());
    });

    test('should_not_take_an_element_when_asking_has_next', () {
      // Arrange
      final cells = boardOfRadius(0).cells();

      // Act
      final first = cells.hasNext();
      final second = cells.hasNext();
      final taken = cells.next();

      // Assert
      expect(first, isTrue);
      expect(second, isTrue);
      expect(taken, const Optional.of(HexCoord.origin));
    });

    test('should_visit_nothing_when_the_board_has_no_cells', () {
      // Arrange
      final board = HexBoard<Pebble>.empty(FigureShape(const []));

      // Act
      final visited = drain(board.cells());

      // Assert
      expect(visited, isEmpty);
    });
  });

  group('neighborsOf', () {
    test(
      'should_yield_six_neighbours_clockwise_from_east_when_cell_is_inner',
      () {
        // Arrange
        final board = boardOfRadius(2);

        // Act
        final neighbours = drain(board.neighborsOf(HexCoord.origin));

        // Assert
        expect(neighbours, [
          const HexCoord(1, 0),
          const HexCoord(0, 1),
          const HexCoord(-1, 1),
          const HexCoord(-1, 0),
          const HexCoord(0, -1),
          const HexCoord(1, -1),
        ]);
      },
    );

    test('should_yield_three_neighbours_when_cell_is_a_corner', () {
      // Arrange
      final board = boardOfRadius(2);

      // Act
      final neighbours = drain(board.neighborsOf(const HexCoord(2, 0)));

      // Assert
      expect(neighbours.toSet(), {
        const HexCoord(1, 0),
        const HexCoord(1, 1),
        const HexCoord(2, -1),
      });
    });

    test('should_yield_four_neighbours_when_cell_is_on_an_edge', () {
      // Arrange
      final board = boardOfRadius(2);

      // Act
      final neighbours = drain(board.neighborsOf(const HexCoord(2, -1)));

      // Assert
      expect(neighbours, hasLength(4));
      expect(neighbours.every((n) => board.isEmptyAt(n)), isTrue);
    });

    test('should_yield_only_cells_on_the_board_when_center_is_outside', () {
      // Arrange
      final board = boardOfRadius(2);

      // Act
      final neighbours = drain(board.neighborsOf(const HexCoord(3, 0)));

      // Assert
      expect(neighbours, [const HexCoord(2, 0)]);
    });

    test('should_yield_nothing_when_board_has_a_single_cell', () {
      // Arrange
      final board = boardOfRadius(0);

      // Act
      final neighbours = drain(board.neighborsOf(HexCoord.origin));

      // Assert
      expect(neighbours, isEmpty);
    });

    test('should_answer_empty_when_neighbours_are_exhausted', () {
      // Arrange
      final neighbours = boardOfRadius(0).neighborsOf(HexCoord.origin);

      // Act
      final next = neighbours.next();

      // Assert
      expect(next, const Optional<HexCoord>.empty());
      expect(neighbours.hasNext(), isFalse);
    });
  });

  group('linesAlong', () {
    test('should_yield_nine_lines_when_walking_one_axis_of_radius_4', () {
      // Arrange
      final board = boardOfRadius(4);

      // Act
      final lengths = {
        for (final axis in HexAxis.values)
          axis: [
            for (final line in drain(board.linesAlong(axis))) line.cells.length,
          ],
      };

      // Assert
      expect(lengths.values, everyElement([5, 6, 7, 8, 9, 8, 7, 6, 5]));
      expect(lengths.keys, HexAxis.values);
    });

    test('should_cover_every_cell_exactly_once_when_walking_one_axis', () {
      // Arrange
      final board = boardOfRadius(3);

      // Act
      final covered = {
        for (final axis in HexAxis.values)
          axis: [
            for (final line in drain(board.linesAlong(axis))) ...line.cells,
          ],
      };

      // Assert
      expect(covered.values.map((cells) => cells.length), [37, 37, 37]);
      expect(
        covered.values.map((cells) => cells.toSet()),
        everyElement(HexagonShape(3).cells),
      );
    });

    test('should_share_one_coordinate_when_cells_are_on_the_same_line', () {
      // Arrange
      final board = boardOfRadius(3);
      int shared(HexAxis axis, HexCoord c) => switch (axis) {
        HexAxis.q => c.q,
        HexAxis.r => c.r,
        HexAxis.s => c.s,
      };

      // Act
      final sharedValueCounts = [
        for (final axis in HexAxis.values)
          for (final line in drain(board.linesAlong(axis)))
            (
              axis: axis,
              lineAxis: line.axis,
              values: {for (final c in line.cells) shared(axis, c)}.length,
            ),
      ];

      // Assert
      expect(sharedValueCounts, hasLength(3 * 7));
      expect(sharedValueCounts.every((l) => l.values == 1), isTrue);
      expect(sharedValueCounts.every((l) => l.lineAxis == l.axis), isTrue);
    });

    test('should_order_lines_and_cells_when_walking_the_q_axis', () {
      // Arrange
      final board = boardOfRadius(1);

      // Act
      final lines = drain(board.linesAlong(HexAxis.q));

      // Assert
      expect(lines.map((l) => l.cells.first.q), [-1, 0, 1]);
      expect(lines[1].cells, [
        const HexCoord(0, -1),
        const HexCoord(0, 0),
        const HexCoord(0, 1),
      ]);
    });

    test('should_order_lines_and_cells_when_walking_the_r_axis', () {
      // Arrange
      final board = boardOfRadius(1);

      // Act
      final lines = drain(board.linesAlong(HexAxis.r));

      // Assert
      expect(lines.map((l) => l.cells.first.r), [-1, 0, 1]);
      expect(lines[1].cells, [
        const HexCoord(-1, 0),
        const HexCoord(0, 0),
        const HexCoord(1, 0),
      ]);
    });

    test('should_order_lines_and_cells_when_walking_the_s_axis', () {
      // Arrange
      final board = boardOfRadius(1);

      // Act
      final lines = drain(board.linesAlong(HexAxis.s));

      // Assert
      expect(lines.map((l) => l.cells.first.s), [-1, 0, 1]);
      expect(lines[1].cells, [
        const HexCoord(-1, 1),
        const HexCoord(0, 0),
        const HexCoord(1, -1),
      ]);
    });

    test('should_yield_one_line_when_the_board_has_one_cell', () {
      // Arrange
      final board = boardOfRadius(0);

      // Act
      final lines = drain(board.linesAlong(HexAxis.q));

      // Assert
      expect(lines, hasLength(1));
      expect(lines.single.cells, [HexCoord.origin]);
    });

    test('should_not_allow_changing_a_line_when_its_cells_are_exposed', () {
      // Arrange
      final line = drain(boardOfRadius(1).linesAlong(HexAxis.q)).first;

      // Act
      void act() => line.cells.add(HexCoord.origin);

      // Assert
      expect(act, throwsUnsupportedError);
    });

    test('should_answer_empty_when_lines_are_exhausted', () {
      // Arrange
      final lines = boardOfRadius(0).linesAlong(HexAxis.r);
      drain(lines);

      // Act
      final next = lines.next();

      // Assert
      expect(next.isPresent, isFalse);
      expect(lines.hasNext(), isFalse);
    });
  });

  group('ring', () {
    test('should_yield_the_center_when_radius_is_zero', () {
      // Arrange
      final board = boardOfRadius(2);

      // Act
      final ring = drain(board.ring(const HexCoord(1, 0), 0));

      // Assert
      expect(ring, [const HexCoord(1, 0)]);
    });

    test('should_yield_six_neighbours_when_radius_is_one', () {
      // Arrange
      final board = boardOfRadius(2);

      // Act
      final ring = drain(board.ring(HexCoord.origin, 1));

      // Assert
      expect(ring, drain(board.neighborsOf(HexCoord.origin)));
    });

    test('should_yield_six_times_radius_cells_when_walking_a_ring', () {
      // Arrange
      final board = boardOfRadius(4);

      // Act
      final rings = {
        for (var radius = 1; radius <= 4; radius++)
          radius: drain(board.ring(HexCoord.origin, radius)),
      };

      // Assert
      expect(
        {for (final MapEntry(:key, :value) in rings.entries) key: value.length},
        {1: 6, 2: 12, 3: 18, 4: 24},
      );
      expect(
        {
          for (final MapEntry(:key, :value) in rings.entries)
            key: value.every((c) => c.distanceTo(HexCoord.origin) == key),
        },
        {1: true, 2: true, 3: true, 4: true},
      );
    });

    test('should_walk_clockwise_from_the_east_corner_when_radius_is_two', () {
      // Arrange
      final board = boardOfRadius(2);

      // Act
      final ring = drain(board.ring(HexCoord.origin, 2));

      // Assert
      expect(ring, [
        const HexCoord(2, 0),
        const HexCoord(1, 1),
        const HexCoord(0, 2),
        const HexCoord(-1, 2),
        const HexCoord(-2, 2),
        const HexCoord(-2, 1),
        const HexCoord(-2, 0),
        const HexCoord(-1, -1),
        const HexCoord(0, -2),
        const HexCoord(1, -2),
        const HexCoord(2, -2),
        const HexCoord(2, -1),
      ]);
    });

    test(
      'should_leave_out_cells_beyond_the_board_when_ring_crosses_the_edge',
      () {
        // Arrange
        final board = boardOfRadius(2);

        // Act
        final ring = drain(board.ring(const HexCoord(2, 0), 1));

        // Assert
        expect(ring.toSet(), {
          const HexCoord(1, 0),
          const HexCoord(1, 1),
          const HexCoord(2, -1),
        });
      },
    );

    test('should_yield_nothing_when_ring_is_entirely_beyond_the_board', () {
      // Arrange
      final board = boardOfRadius(1);

      // Act
      final ring = drain(board.ring(HexCoord.origin, 5));

      // Assert
      expect(ring, isEmpty);
    });

    test('should_throw_argument_error_when_ring_radius_is_negative', () {
      // Arrange
      final board = boardOfRadius(2);

      // Act
      void act() => board.ring(HexCoord.origin, -1);

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_answer_empty_when_ring_is_exhausted', () {
      // Arrange
      final ring = boardOfRadius(1).ring(HexCoord.origin, 0);
      drain(ring);

      // Act
      final next = ring.next();

      // Assert
      expect(next.isPresent, isFalse);
      expect(ring.hasNext(), isFalse);
    });
  });
}
