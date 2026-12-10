import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

void main() {
  group('PlacePiece', () {
    // APP-04 lines_values #01
    test('should_be_equal_when_tray_position_and_anchor_are_the_same', () {
      // Arrange
      const move = PlacePiece(1, HexCoord(2, -1));

      // Act
      final sameHash =
          move.hashCode == const PlacePiece(1, HexCoord(2, -1)).hashCode;

      // Assert
      expect(move, const PlacePiece(1, HexCoord(2, -1)));
      expect(sameHash, isTrue);
      expect(move, isNot(const PlacePiece(0, HexCoord(2, -1))));
      expect(move, isNot(const PlacePiece(1, HexCoord(0, 0))));
      expect(move.toString(), 'PlacePiece(1, HexCoord(2, -1))');
    });
  });

  group('ColoredPiece', () {
    // APP-04 lines_values #02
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
      final sameHash = piece.hashCode == same.hashCode;

      // Assert
      expect(piece, same);
      expect(sameHash, isTrue);
      expect(piece, isNot(ColoredPiece(piece.shape, TileColor.red)));
      expect(
        piece,
        isNot(ColoredPiece(Piece(const [HexCoord.origin]), TileColor.green)),
      );
      expect(piece.toString(), contains('green'));
    });
  });
}
