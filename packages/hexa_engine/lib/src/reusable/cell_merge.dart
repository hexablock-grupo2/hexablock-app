import '../geometry/hex_coord.dart';

/// One merge of a slide: where it happened and the cell it produced.
final class CellMerge<TCell extends Object> {
  const CellMerge(this.at, this.cell);

  final HexCoord at;
  final TCell cell;
}
