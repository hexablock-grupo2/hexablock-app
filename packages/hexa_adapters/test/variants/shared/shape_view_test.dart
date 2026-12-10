import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/shared/shape_view.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  group('shapeView', () {
    test('should_list_every_cell_as_offset_when_piece_has_three_cells', () {
      // Arrange
      final piece = Piece(const [
        HexCoord(0, 0),
        HexCoord(1, 0),
        HexCoord(0, 1),
      ]);

      // Act
      final view = shapeView(piece);

      // Assert
      expect(view.cells, const [
        CellView(q: 0, r: 0),
        CellView(q: 1, r: 0),
        CellView(q: 0, r: 1),
      ]);
    });

    test('should_paint_every_cell_when_colour_is_given', () {
      // Arrange
      final piece = Piece(const [HexCoord(0, 0), HexCoord(1, 0)]);

      // Act
      final view = shapeView(piece, color: const Optional.of('red'));

      // Assert
      expect(view.cells.map((cell) => cell.color), [
        const Optional.of('red'),
        const Optional.of('red'),
      ]);
    });
  });
}
