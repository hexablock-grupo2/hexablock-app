import 'package:hexa_engine/hexa_engine.dart';

import '../views/cell_view.dart';

/// How one variant draws a full cell (Strategy). Each variant has its own;
/// [BoardViewMapper] draws the empty cells.
abstract interface class ICellViewMapper<TCell extends Object> {
  /// [cell], which is at [at], as the screen draws it.
  CellView toCellView(HexCoord at, TCell cell);
}
