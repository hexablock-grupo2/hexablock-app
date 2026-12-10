import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

void main() {
  group('ColoredPiece', () {
    test('should_be_equal_when_shape_and_colour_are_the_same', () {
      // Arrange
      final piece = ColoredPiece(
        Piece(const [HexCoord(0, 0), HexCoord(1, 0)]),
        TileColor.green,
      );
      final same = ColoredPiece(
        Piece(const [HexCoord(1, 0), HexCoord(0, 0)]),
        TileColor.green,
      );

      // Act
      final equal = piece == same;

      // Assert
      expect(equal, isTrue);
    });

    test('should_differ_when_the_colour_or_the_shape_changes', () {
      // Arrange
      final piece = ColoredPiece(
        Piece(const [HexCoord(0, 0), HexCoord(1, 0)]),
        TileColor.green,
      );

      // Act
      final otherColour = ColoredPiece(piece.shape, TileColor.red);
      final otherShape = ColoredPiece(
        Piece(const [HexCoord.origin]),
        TileColor.green,
      );

      // Assert
      expect(piece, isNot(otherColour));
      expect(piece, isNot(otherShape));
    });
  });
}
