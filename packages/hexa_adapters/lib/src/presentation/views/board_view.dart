import 'package:meta/meta.dart';

import 'cell_view.dart';

/// A board, or the shape of a piece, as the screen draws it: every cell
/// once, empty or not.
@immutable
final class BoardView {
  const BoardView(this.cells);

  /// A board with no cells.
  static const BoardView empty = BoardView([]);

  final List<CellView> cells;
}
