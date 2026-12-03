import 'board_shape.dart';
import 'hex_coord.dart';

/// Any set of cells, such as the figure of a Hexa Fit level.
final class FigureShape implements IBoardShape {
  FigureShape(Iterable<HexCoord> cells) : _cells = Set.unmodifiable(cells);

  final Set<HexCoord> _cells;

  @override
  Set<HexCoord> get cells => _cells;

  @override
  bool contains(HexCoord coord) => _cells.contains(coord);
}
