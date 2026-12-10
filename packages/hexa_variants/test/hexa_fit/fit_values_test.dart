import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

void main() {
  const piece = PieceId(7);
  const anchor = HexCoord(1, 2);

  group('moves', () {
    // APP-05 fit_values #01
    test('should_be_equal_when_piece_and_anchor_are_the_same', () {
      // Arrange
      const first = PlaceFitPiece(piece, anchor);
      const same = PlaceFitPiece(piece, anchor);
      const elsewhere = PlaceFitPiece(piece, HexCoord(0, 0));
      const other = PlaceFitPiece(PieceId(8), anchor);

      // Act
      final sameHash = first.hashCode == same.hashCode;

      // Assert
      expect(first, same);
      expect(sameHash, isTrue);
      expect(first, isNot(elsewhere));
      expect(first, isNot(other));
      expect(first.toString(), 'PlaceFitPiece(7, HexCoord(1, 2))');
    });

    // APP-05 fit_values #02
    test('should_be_equal_when_the_removed_piece_is_the_same', () {
      // Arrange
      const first = RemoveFitPiece(piece);
      const same = RemoveFitPiece(piece);
      const other = RemoveFitPiece(PieceId(8));

      // Act
      final sameHash = first.hashCode == same.hashCode;

      // Assert
      expect(first, same);
      expect(sameHash, isTrue);
      expect(first, isNot(other));
      expect(first.toString(), 'RemoveFitPiece(7)');
    });

    // APP-05 fit_values #03
    test('should_be_equal_when_piece_and_direction_are_the_same', () {
      // Arrange
      const first = RotateFitPiece(piece, RotationDirection.clockwise);
      const same = RotateFitPiece(piece, RotationDirection.clockwise);
      const other = RotateFitPiece(piece, RotationDirection.counterclockwise);

      // Act
      final sameHash = first.hashCode == same.hashCode;

      // Assert
      expect(first, same);
      expect(sameHash, isTrue);
      expect(first, isNot(other));
      expect(first.toString(), 'RotateFitPiece(7, clockwise)');
    });

    // APP-05 fit_values #04
    test('should_not_be_equal_when_the_kind_of_move_differs', () {
      // Arrange
      const place = PlaceFitPiece(piece, anchor);
      const remove = RemoveFitPiece(piece);

      // Act
      final equal = place == remove;

      // Assert
      expect(equal, isFalse);
    });
  });

  group('pieces', () {
    // APP-05 fit_values #05
    test('should_be_equal_when_id_and_shape_are_the_same', () {
      // Arrange
      final shape = Piece(const [HexCoord(0, 0), HexCoord(1, 0)]);
      final first = FitPiece(piece, shape);
      final same = FitPiece(
        piece,
        Piece(const [HexCoord(1, 0), HexCoord(0, 0)]),
      );
      final turned = first.rotated(RotationDirection.clockwise);

      // Act
      final sameHash = first.hashCode == same.hashCode;

      // Assert
      expect(first, same);
      expect(sameHash, isTrue);
      expect(first, isNot(turned));
      expect(first, isNot(FitPiece(const PieceId(8), shape)));
      expect(first.area(), 2);
      expect(first.toString(), startsWith('FitPiece(7, '));
    });

    // APP-05 fit_values #06
    test('should_be_equal_when_the_number_is_the_same', () {
      // Arrange
      const first = PieceId(3);

      // Act
      final sameHash = first.hashCode == const PieceId(3).hashCode;

      // Assert
      expect(first, const PieceId(3));
      expect(sameHash, isTrue);
      expect(first, isNot(const PieceId(4)));
      expect(first.toString(), 'PieceId(3)');
    });

    // APP-05 fit_values #07
    test('should_be_equal_when_the_limits_are_the_same', () {
      // Arrange
      const first = StarThresholds(maxMoves: 5, maxTime: Duration(seconds: 30));
      const same = StarThresholds(maxMoves: 5, maxTime: Duration(seconds: 30));

      // Act
      final sameHash = first.hashCode == same.hashCode;

      // Assert
      expect(first, same);
      expect(sameHash, isTrue);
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
