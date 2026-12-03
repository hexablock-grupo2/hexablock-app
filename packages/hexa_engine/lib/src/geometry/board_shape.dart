import 'hex_coord.dart';

/// Which cells exist on a board.
///
/// A new board shape is a new class that implements this interface; the
/// board itself never changes (open/closed principle).
abstract interface class IBoardShape {
  /// Every cell of the shape.
  Set<HexCoord> get cells;

  /// Whether [coord] is a cell of the shape.
  bool contains(HexCoord coord);
}
