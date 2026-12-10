import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../../presentation/views/board_view.dart';
import '../../presentation/views/cell_view.dart';

/// The cells of [shape] as offsets from its anchor, all with the palette
/// token [color], for a piece shown in the tray.
BoardView shapeView(
  Piece shape, {
  Optional<String> color = const Optional.empty(),
}) => BoardView(
  List.unmodifiable([
    for (final cell in shape.placedAt(HexCoord.origin))
      CellView(q: cell.q, r: cell.r, color: color),
  ]),
);
