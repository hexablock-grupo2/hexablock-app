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
  const BoardView(this.cells);

  /// A board with no cells.
  static const BoardView empty = BoardView([]);

  final List<CellView> cells;

  @override
  bool operator ==(Object other) =>
      other is BoardView && sameElements(other.cells, cells);

  @override
  int get hashCode => Object.hashAll(cells);
}
