import 'hex_axis.dart';
import 'hex_coord.dart';

/// One full line of a board along an axis, with its cells in order.
final class HexLine {
  HexLine(this.axis, Iterable<HexCoord> cells)
    : cells = List.unmodifiable(cells);

  final HexAxis axis;

  /// The cells of the line, from one end to the other.
  final List<HexCoord> cells;
}
