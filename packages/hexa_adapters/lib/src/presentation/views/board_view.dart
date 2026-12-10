import 'package:meta/meta.dart';

import 'cell_view.dart';
import 'value_equality.dart';

/// A board, or the shape of a piece, as the screen draws it: every cell
/// once, empty or not.
///
/// [cells] is not copied, so whoever builds the board must not change the
/// list afterwards.
@immutable
final class BoardView {
  const BoardView(this.cells, {this.cellsCanStack = false});

  /// A board with no cells.
  static const BoardView empty = BoardView([]);

  final List<CellView> cells;

  /// Whether a cell of this board may hold a pile, now or later. The screen
  /// keeps room for piles for as long as the board says so, so it does not
  /// change its size when the first pile appears or the last one goes.
  final bool cellsCanStack;

  @override
  bool operator ==(Object other) =>
      other is BoardView &&
      other.cellsCanStack == cellsCanStack &&
      sameElements(other.cells, cells);

  @override
  int get hashCode => Object.hash(cellsCanStack, Object.hashAll(cells));
}
