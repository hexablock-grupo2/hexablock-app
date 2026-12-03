import 'package:hexa_engine/hexa_engine.dart';

import 'piece_id.dart';
import 'rotation_direction.dart';

/// A move of Hexa Fit: place a piece on the figure, take it off, or turn it.
///
/// A closed set, so it is `sealed`: the rules handle every case and the
/// compiler checks none is missing. The three moves live in this file
/// because a sealed class only allows subclasses in its own file.
///
/// Turning is a move like the other two (§1.5 lists "rotar pieza" as a move
/// of Hexa Fit), so it counts for the "few moves" star and can be undone.
sealed class FitMove {
  const FitMove(this.piece);

  final PieceId piece;
}

/// Puts [piece], turned as it is now, with its anchor on [anchor].
final class PlaceFitPiece extends FitMove {
  const PlaceFitPiece(super.piece, this.anchor);

  final HexCoord anchor;

  @override
  bool operator ==(Object other) =>
      other is PlaceFitPiece && other.piece == piece && other.anchor == anchor;

  @override
  int get hashCode => Object.hash(piece, anchor);

  @override
  String toString() => 'PlaceFitPiece(${piece.value}, $anchor)';
}

/// Takes [piece] off the figure, so it can be placed again elsewhere. It
/// goes back to the tray turned as it was.
final class RemoveFitPiece extends FitMove {
  const RemoveFitPiece(super.piece);

  @override
  bool operator ==(Object other) =>
      other is RemoveFitPiece && other.piece == piece;

  @override
  int get hashCode => piece.hashCode;

  @override
  String toString() => 'RemoveFitPiece(${piece.value})';
}

/// Turns [piece] one step of 60 degrees towards [direction]. Only a piece
/// that is not on the figure can be turned: a placed piece is taken off
/// first.
final class RotateFitPiece extends FitMove {
  const RotateFitPiece(super.piece, this.direction);

  final RotationDirection direction;

  @override
  bool operator ==(Object other) =>
      other is RotateFitPiece &&
      other.piece == piece &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(piece, direction);

  @override
  String toString() => 'RotateFitPiece(${piece.value}, ${direction.name})';
}
