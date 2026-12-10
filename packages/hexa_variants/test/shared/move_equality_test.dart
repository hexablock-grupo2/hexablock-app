import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

/// Moves are compared by what they ask for, so a set keeps one of each.
void main() {
  const piece = PieceId(7);
  const anchor = HexCoord(1, 2);

  group('moves', () {
    test('should_keep_one_move_when_two_slides_have_the_same_direction', () {
      // Arrange
      const moves = [
        Slide(HexDirection.east),
        Slide(HexDirection.east),
        Slide(HexDirection.west),
      ];

      // Act
      final distinct = moves.toSet();

      // Assert
      expect(distinct, hasLength(2));
    });

    test('should_keep_one_move_when_two_placements_are_the_same', () {
      // Arrange
      const moves = [
        PlacePiece(1, anchor),
        PlacePiece(1, anchor),
        PlacePiece(0, anchor),
        PlacePiece(1, HexCoord.origin),
      ];

      // Act
      final distinct = moves.toSet();

      // Assert
      expect(distinct, hasLength(3));
    });

    test('should_keep_one_move_when_two_stacks_go_to_the_same_cell', () {
      // Arrange
      const moves = [
        PlaceStack(anchor),
        PlaceStack(anchor),
        PlaceStack(HexCoord.origin),
      ];

      // Act
      final distinct = moves.toSet();

      // Assert
      expect(distinct, hasLength(2));
    });

    test('should_keep_one_move_when_two_fit_moves_are_the_same', () {
      // Arrange
      const moves = <FitMove>[
        PlaceFitPiece(piece, anchor),
        PlaceFitPiece(piece, anchor),
        PlaceFitPiece(piece, HexCoord.origin),
        PlaceFitPiece(PieceId(8), anchor),
        RemoveFitPiece(piece),
        RemoveFitPiece(piece),
        RemoveFitPiece(PieceId(8)),
        RotateFitPiece(piece, RotationDirection.clockwise),
        RotateFitPiece(piece, RotationDirection.clockwise),
        RotateFitPiece(piece, RotationDirection.counterclockwise),
      ];

      // Act
      final distinct = moves.toSet();

      // Assert: 3 placements, 2 removals and 2 rotations
      expect(distinct, hasLength(7));
    });
  });
}
