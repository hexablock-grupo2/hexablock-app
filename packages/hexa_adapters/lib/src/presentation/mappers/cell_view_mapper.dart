import 'package:hexa_engine/hexa_engine.dart';

import '../views/cell_view.dart';

/// How one variant draws a full cell (Strategy). Each variant has its own;
/// [BoardViewMapper] draws the empty cells.
abstract interface class ICellViewMapper<TCell extends Object> {
  /// Whether a cell of this variant may be drawn as a pile of layers. The
  /// board view carries it, so the screen keeps room for the piles.
  bool get cellsCanStack;

  /// [cell], which is at [at], as the screen draws it.
  CellView toCellView(HexCoord at, TCell cell);
}
