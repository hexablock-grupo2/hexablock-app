import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/cell_view_mapper.dart';
import '../../presentation/views/cell_view.dart';

/// Draws a Hexa Lines cell in the colour it holds.
final class LinesCellViewMapper implements ICellViewMapper<TileColor> {
  const LinesCellViewMapper();

  @override
  bool get cellsCanStack => false;

  @override
  CellView toCellView(HexCoord at, TileColor cell) =>
      CellView(q: at.q, r: at.r, color: Optional.of(cell.name));
}
