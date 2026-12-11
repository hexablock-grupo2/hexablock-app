import '../geometry/hex_coord.dart';

/// Where one cell of a slide was and where it ended. Both are the same when
/// it did not move.
final class CellSlide {
  const CellSlide(this.from, this.to);

  final HexCoord from;
  final HexCoord to;
}
