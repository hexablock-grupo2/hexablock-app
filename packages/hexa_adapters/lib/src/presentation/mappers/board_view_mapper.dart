import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../views/board_view.dart';
import '../views/cell_view.dart';
import 'cell_view_mapper.dart';

/// Draws any board: every cell of its shape once. Full cells are drawn by
/// the variant's [ICellViewMapper]; empty cells have only their coordinates.
final class BoardViewMapper<TCell extends Object> {
  const BoardViewMapper(this._cells);

  final ICellViewMapper<TCell> _cells;

  BoardView map(HexBoard<TCell> board) {
    final views = <CellView>[];
    final coords = board.cells();
    while (coords.hasNext()) {
      if (coords.next() case Present(value: final at)) {
        views.add(cellAt(board, at));
      }
    }
    return BoardView(
      List.unmodifiable(views),
      cellsCanStack: _cells.cellsCanStack,
    );
  }

  /// The one cell of [board] at [at].
  CellView cellAt(HexBoard<TCell> board, HexCoord at) =>
      switch (board.cellAt(at)) {
        Present(value: final cell) => _cells.toCellView(at, cell),
        Empty() => CellView(q: at.q, r: at.r),
      };
}
