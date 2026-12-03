import 'package:hexa_engine/hexa_engine.dart';

import 'piece_id.dart';
import 'rotation_direction.dart';

/// One piece of a Hexa Fit level: its id and its shape, as it is turned now.
final class FitPiece {
  const FitPiece(this.id, this.shape);

  final PieceId id;
  final Piece shape;

  /// How many cells the piece covers.
  int area() => shape.placedAt(HexCoord.origin).length;

  /// The same piece turned one step of 60 degrees towards [direction]. A
  /// turned piece is a piece like any other: only its shape changes.
  FitPiece rotated(RotationDirection direction) => FitPiece(
    id,
    shape.rotated60(switch (direction) {
      RotationDirection.clockwise => 1,
      RotationDirection.counterclockwise => -1,
    }),
  );

  @override
  bool operator ==(Object other) =>
      other is FitPiece && other.id == id && other.shape == shape;

  @override
  int get hashCode => Object.hash(id, shape);

  @override
  String toString() => 'FitPiece(${id.value}, $shape)';
}
