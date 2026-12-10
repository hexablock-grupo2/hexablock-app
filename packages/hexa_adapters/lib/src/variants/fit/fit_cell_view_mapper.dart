import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/cell_view_mapper.dart';
import '../../presentation/views/cell_view.dart';

/// Draws a covered Hexa Fit cell in the colour of the piece that covers it.
final class FitCellViewMapper implements ICellViewMapper<PieceId> {
  const FitCellViewMapper();

  @override
  bool get cellsCanStack => false;

  /// The palette token of the piece [id], also used by the tray.
  static String colorOf(PieceId id) => 'piece-${id.value}';

  @override
  CellView toCellView(HexCoord at, PieceId cell) =>
      CellView(q: at.q, r: at.r, color: Optional.of(colorOf(cell)));
}
