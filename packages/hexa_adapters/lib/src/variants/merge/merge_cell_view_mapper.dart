import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/cell_view_mapper.dart';
import '../../presentation/views/cell_view.dart';

/// Draws a Hexa Merge tile: its number as the label and `tile-<number>` as
/// the colour, so each power of two has its own colour.
final class MergeCellViewMapper implements ICellViewMapper<NumberTile> {
  const MergeCellViewMapper();

  @override
  bool get cellsCanStack => false;

  @override
  CellView toCellView(HexCoord at, NumberTile cell) => CellView(
    q: at.q,
    r: at.r,
    color: Optional.of('tile-${cell.value}'),
    label: Optional.of('${cell.value}'),
  );
}
