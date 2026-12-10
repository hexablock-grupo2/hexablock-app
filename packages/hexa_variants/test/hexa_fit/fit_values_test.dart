import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

void main() {
  const piece = PieceId(7);

  group('FitPiece', () {
    test('should_be_equal_when_id_and_shape_are_the_same', () {
      // Arrange
      final first = FitPiece(
        piece,
        Piece(const [HexCoord(0, 0), HexCoord(1, 0)]),
      );
      final same = FitPiece(
        piece,
        Piece(const [HexCoord(1, 0), HexCoord(0, 0)]),
      );

      // Act
      final equal = first == same;

      // Assert
      expect(equal, isTrue);
    });

    test('should_differ_when_the_shape_is_turned_or_the_id_changes', () {
      // Arrange
      final shape = Piece(const [HexCoord(0, 0), HexCoord(1, 0)]);
      final first = FitPiece(piece, shape);

      // Act
      final turned = first.rotated(RotationDirection.clockwise);
      final renamed = FitPiece(const PieceId(8), shape);

      // Assert
      expect(first, isNot(turned));
      expect(first, isNot(renamed));
    });

    test('should_cover_as_many_cells_as_the_shape_has_when_area_is_asked', () {
      // Arrange
      final first = FitPiece(
        piece,
        Piece(const [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0)]),
      );

      // Act
      final area = first.area();

      // Assert
      expect(area, 3);
    });
  });

  group('PieceId', () {
    test('should_be_equal_when_the_number_is_the_same', () {
      // Arrange
      const first = PieceId(3);

      // Act
      final equal = first == const PieceId(3);

      // Assert
      expect(equal, isTrue);
      expect(first, isNot(const PieceId(4)));
    });
  });

  group('StarThresholds', () {
    test('should_be_equal_when_the_limits_are_the_same', () {
      // Arrange
      const first = StarThresholds(maxMoves: 5, maxTime: Duration(seconds: 30));

      // Act
      final equal =
          first ==
          const StarThresholds(maxMoves: 5, maxTime: Duration(seconds: 30));

      // Assert
      expect(equal, isTrue);
      expect(
        first,
        isNot(
          const StarThresholds(maxMoves: 6, maxTime: Duration(seconds: 30)),
        ),
      );
      expect(
        first,
        isNot(
          const StarThresholds(maxMoves: 5, maxTime: Duration(seconds: 31)),
        ),
      );
    });
  });
}
