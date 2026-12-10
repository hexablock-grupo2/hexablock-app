import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/cell_view_mapper.dart';
import '../../presentation/views/cell_view.dart';
import '../../serializers/stack_chips.dart';

/// Draws a Hexa Sort stack: its top colour as the colour and every chip, from
/// the bottom up, as a layer.
final class SortCellViewMapper implements ICellViewMapper<ColorStack> {
  const SortCellViewMapper();

  @override
  bool get cellsCanStack => true;

  @override
  CellView toCellView(HexCoord at, ColorStack cell) => stackView(at, cell);
}

/// [stack] as a cell at [at]. The tray draws the next stack the same way.
CellView stackView(HexCoord at, ColorStack stack) => CellView(
  q: at.q,
  r: at.r,
  color: Optional.of(stack.topColor().name),
  layers: List.unmodifiable([for (final chip in stackChips(stack)) chip.name]),
);
