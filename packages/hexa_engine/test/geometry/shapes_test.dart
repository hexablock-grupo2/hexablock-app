import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  group('HexagonShape', () {
    test('should_contain_one_cell_when_radius_is_zero', () {
      // Arrange
      final shape = HexagonShape(0);

      // Act
      final cells = shape.cells;

      // Assert
      expect(cells, {HexCoord.origin});
    });

    test('should_contain_7_cells_when_radius_is_1', () {
      // Arrange
      final shape = HexagonShape(1);

      // Act
      final cells = shape.cells;

      // Assert
      expect(cells, hasLength(7));
    });

    test('should_contain_19_cells_when_radius_is_2', () {
      // Arrange
      final shape = HexagonShape(2);

      // Act
      final cells = shape.cells;

      // Assert
      expect(cells, hasLength(19));
    });

    test('should_contain_61_cells_when_radius_is_4', () {
      // Arrange
      final shape = HexagonShape(4);

      // Act
      final cells = shape.cells;

      // Assert
      expect(cells, hasLength(61));
    });

    test('should_contain_only_cells_within_radius_when_cells_are_listed', () {
      // Arrange
      final shape = HexagonShape(3);

      // Act
      final distances = [
        for (final cell in shape.cells) cell.distanceTo(HexCoord.origin),
      ];

      // Assert
      expect(distances.every((d) => d <= 3), isTrue);
      expect(distances.where((d) => d == 3), hasLength(18));
    });

    test(
      'should_agree_with_listed_cells_when_asked_if_it_contains_a_coord',
      () {
        // Arrange
        final shape = HexagonShape(2);

        // Act
        final mismatches = [
          for (var q = -4; q <= 4; q++)
            for (var r = -4; r <= 4; r++)
              if (shape.contains(HexCoord(q, r)) !=
                  shape.cells.contains(HexCoord(q, r)))
                HexCoord(q, r),
        ];

        // Assert
        expect(mismatches, isEmpty);
      },
    );

    test('should_not_contain_coord_when_it_is_one_step_beyond_the_radius', () {
      // Arrange
      final shape = HexagonShape(2);

      // Act
      final edge = shape.contains(const HexCoord(2, 0));
      final beyond = shape.contains(const HexCoord(3, 0));
      final beyondCorner = shape.contains(const HexCoord(2, 1));

      // Assert
      expect(edge, isTrue);
      expect(beyond, isFalse);
      expect(beyondCorner, isFalse);
    });

    test('should_throw_argument_error_when_radius_is_negative', () {
      // Arrange
      HexagonShape build() => HexagonShape(-1);

      // Act
      final act = build;

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_not_allow_changing_cells_when_cells_are_exposed', () {
      // Arrange
      final shape = HexagonShape(1);

      // Act
      void act() => shape.cells.add(const HexCoord(9, 9));

      // Assert
      expect(act, throwsUnsupportedError);
    });
  });

  group('FigureShape', () {
    test('should_contain_only_listed_cells_when_built_from_a_figure', () {
      // Arrange
      final shape = FigureShape(const [HexCoord(0, 0), HexCoord(1, 0)]);

      // Act
      final inside = shape.contains(const HexCoord(1, 0));
      final outside = shape.contains(const HexCoord(0, 1));

      // Assert
      expect(inside, isTrue);
      expect(outside, isFalse);
      expect(shape.cells, {const HexCoord(0, 0), const HexCoord(1, 0)});
    });

    test('should_ignore_later_changes_when_source_list_is_modified', () {
      // Arrange
      final source = [const HexCoord(0, 0)];
      final shape = FigureShape(source);

      // Act
      source.add(const HexCoord(5, 5));

      // Assert
      expect(shape.contains(const HexCoord(5, 5)), isFalse);
      expect(shape.cells, hasLength(1));
    });

    test('should_count_a_cell_once_when_it_is_listed_twice', () {
      // Arrange
      final shape = FigureShape(const [HexCoord(1, 1), HexCoord(1, 1)]);

      // Act
      final cells = shape.cells;

      // Assert
      expect(cells, hasLength(1));
    });

    test('should_be_empty_when_built_without_cells', () {
      // Arrange
      final shape = FigureShape(const []);

      // Act
      final contains = shape.contains(HexCoord.origin);

      // Assert
      expect(shape.cells, isEmpty);
      expect(contains, isFalse);
    });

    test('should_not_allow_changing_cells_when_cells_are_exposed', () {
      // Arrange
      final shape = FigureShape(const [HexCoord(0, 0)]);

      // Act
      void act() => shape.cells.add(const HexCoord(9, 9));

      // Assert
      expect(act, throwsUnsupportedError);
    });
  });
}
