import 'hex_coord.dart';

/// The six directions from a cell to its neighbours, listed clockwise.
///
/// A closed set that never grows, so an enum is enough.
enum HexDirection {
  east(HexCoord(1, 0)),
  southEast(HexCoord(0, 1)),
  southWest(HexCoord(-1, 1)),
  west(HexCoord(-1, 0)),
  northWest(HexCoord(0, -1)),
  northEast(HexCoord(1, -1));

  const HexDirection(this.offset);

  /// The step from a cell to its neighbour in this direction.
  final HexCoord offset;

  /// The direction that points the other way.
  HexDirection get opposite => values[(index + 3) % values.length];
}
