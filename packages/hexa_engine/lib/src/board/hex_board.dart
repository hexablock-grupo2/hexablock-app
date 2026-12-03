import 'package:hexa_common/hexa_common.dart';

import '../geometry/board_shape.dart';
import '../geometry/hex_axis.dart';
import '../geometry/hex_coord.dart';
import '../geometry/hex_line.dart';
import 'axis_line_iterator.dart';
import 'cell_iterator.dart';
import 'hex_iterator.dart';
import 'neighbor_iterator.dart';
import 'ring_iterator.dart';

/// The single generic board shared by the four variants.
///
/// Immutable: [put] and [clear] return a new board. Only the cells of its
/// [IBoardShape] exist; each one is empty or holds a `TCell`.
///
/// Bounded generic: `TCell extends Object`, because [cellAt] returns an
/// `Optional<TCell>`, which only holds non-null values. An empty cell is
/// `Optional.empty()`, never a cell holding null.
final class HexBoard<TCell extends Object> {
  /// A board with the cells of [shape], all empty.
  HexBoard.empty(IBoardShape shape)
    : this._(shape, Map<HexCoord, TCell>.unmodifiable({}));

  HexBoard._(this._shape, this._cells);

  final IBoardShape _shape;
  final Map<HexCoord, TCell> _cells;

  /// What [coord] holds: empty when the cell is empty or outside the board.
  Optional<TCell> cellAt(HexCoord coord) {
    final cell = _cells[coord];
    return cell == null ? Optional<TCell>.empty() : Optional.of(cell);
  }

  /// Whether [coord] is a cell of the board and holds nothing. A coordinate
  /// outside the board is not empty: it does not exist.
  bool isEmptyAt(HexCoord coord) =>
      _shape.contains(coord) && !_cells.containsKey(coord);

  /// Every cell of the board, by `q` and then by `r`.
  IHexIterator<HexCoord> cells() => CellIterator(_shape);

  /// The neighbours of [coord] that are on the board.
  IHexIterator<HexCoord> neighborsOf(HexCoord coord) =>
      NeighborIterator(_shape, coord);

  /// Every line of the board along [axis].
  IHexIterator<HexLine> linesAlong(HexAxis axis) =>
      AxisLineIterator(_shape, axis);

  /// The cells of the board exactly [radius] steps away from [center].
  IHexIterator<HexCoord> ring(HexCoord center, int radius) =>
      RingIterator(_shape, center, radius);

  /// A new board where [coord] holds [cell].
  ///
  /// Throws [ArgumentError] when [coord] is outside the board: the rules
  /// check a move before applying it, so this is a programming error.
  HexBoard<TCell> put(HexCoord coord, TCell cell) {
    if (!_shape.contains(coord)) {
      throw ArgumentError.value(coord, 'coord', 'is outside the board');
    }
    return HexBoard._(_shape, Map.unmodifiable({..._cells, coord: cell}));
  }

  /// A new board where [coord] is empty. Returns this board when [coord] was
  /// already empty.
  HexBoard<TCell> clear(HexCoord coord) {
    if (!_cells.containsKey(coord)) {
      return this;
    }
    return HexBoard._(_shape, Map.unmodifiable({..._cells}..remove(coord)));
  }
}
