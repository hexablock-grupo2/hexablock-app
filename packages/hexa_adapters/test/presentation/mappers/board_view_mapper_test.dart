import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../../support/fake_cell.dart';

/// Draws a fake cell with its name as the colour.
final class _NameAsColorMapper implements ICellViewMapper<FakeCell> {
  _NameAsColorMapper({this.cellsCanStack = false});

  @override
  final bool cellsCanStack;

  @override
  CellView toCellView(HexCoord at, FakeCell cell) =>
      CellView(q: at.q, r: at.r, color: Optional.of(cell.name));
}

void main() {
  group('BoardViewMapper', () {
    test('should_map_every_shape_cell_when_board_has_empty_and_full_cells', () {
      // Arrange
      final shape = HexagonShape(1);
      final board = HexBoard<FakeCell>.empty(shape)
          .put(HexCoord.origin, const FakeCell('a'))
          .put(const HexCoord(1, -1), const FakeCell('b'));
      final mapper = BoardViewMapper<FakeCell>(_NameAsColorMapper());

      // Act
      final view = mapper.map(board);

      // Assert
      final coords = view.cells.map((cell) => HexCoord(cell.q, cell.r));
      expect(coords, hasLength(shape.cells.length));
      expect(coords.toSet(), equals(shape.cells));
      final colors = {
        for (final cell in view.cells) HexCoord(cell.q, cell.r): cell.color,
      };
      expect(colors[HexCoord.origin], const Optional.of('a'));
      expect(colors[const HexCoord(1, -1)], const Optional.of('b'));
      final emptyCells = view.cells.where((cell) => !cell.color.isPresent);
      expect(emptyCells, hasLength(shape.cells.length - 2));
    });

    test('should_map_one_cell_when_it_is_full_or_empty', () {
      // Arrange
      final board = HexBoard<FakeCell>.empty(HexagonShape(1))
          .put(HexCoord.origin, const FakeCell('a'));
      final mapper = BoardViewMapper<FakeCell>(_NameAsColorMapper());

      // Act
      final full = mapper.cellAt(board, HexCoord.origin);
      final empty = mapper.cellAt(board, const HexCoord(1, 0));

      // Assert
      expect(full, const CellView(q: 0, r: 0, color: Optional.of('a')));
      expect(empty, const CellView(q: 1, r: 0));
    });

    test('should_say_cells_can_stack_when_the_cell_mapper_says_so', () {
      // Arrange
      final board = HexBoard<FakeCell>.empty(HexagonShape(1));
      final stacking = BoardViewMapper<FakeCell>(
        _NameAsColorMapper(cellsCanStack: true),
      );
      final flat = BoardViewMapper<FakeCell>(_NameAsColorMapper());

      // Act
      final stackingView = stacking.map(board);
      final flatView = flat.map(board);

      // Assert
      expect(stackingView.cellsCanStack, isTrue);
      expect(flatView.cellsCanStack, isFalse);
    });
  });
}
