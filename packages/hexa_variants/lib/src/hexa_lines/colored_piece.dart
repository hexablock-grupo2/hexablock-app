import 'package:hexa_engine/hexa_engine.dart';

import '../shared/tile_color.dart';

/// A piece of the Hexa Lines tray: a shape and the colour its cells take on
/// the board.
final class ColoredPiece {
  const ColoredPiece(this.shape, this.color);

  final Piece shape;
  final TileColor color;

  @override
  bool operator ==(Object other) =>
      other is ColoredPiece && other.shape == shape && other.color == color;

  @override
  int get hashCode => Object.hash(shape, color);

  @override
  String toString() => 'ColoredPiece($shape, ${color.name})';
}
