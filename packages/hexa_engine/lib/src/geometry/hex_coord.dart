import 'hex_direction.dart';

/// The position of a cell on the hex grid, in axial coordinates (q, r).
///
/// Each cell also has a third coordinate, s = -q - r, so q + r + s is always
/// 0 (cube coordinates). A step to a neighbour changes two of the three
/// coordinates by one, in opposite directions, which turns distance and
/// rotation into simple arithmetic.
///
/// Immutable: two coordinates are equal when their q and r are equal.
final class HexCoord {
  const HexCoord(this.q, this.r);

  /// The centre of the grid.
  static const HexCoord origin = HexCoord(0, 0);

  final int q;
  final int r;

  /// The third cube coordinate, derived from the other two: q + r + s is
  /// always 0.
  int get s => -q - r;

  /// The adjacent coordinate in [direction].
  HexCoord neighbor(HexDirection direction) =>
      HexCoord(q + direction.offset.q, r + direction.offset.r);

  /// The number of steps between this coordinate and [other].
  ///
  /// Each step changes two of q, r and s by one, so the number of steps is
  /// half of the total change |dq| + |dr| + |ds|.
  int distanceTo(HexCoord other) {
    final dq = q - other.q;
    final dr = r - other.r;
    final ds = s - other.s;
    return (dq.abs() + dr.abs() + ds.abs()) ~/ 2;
  }

  /// This coordinate rotated around [center] by [steps] turns of 60 degrees,
  /// clockwise. A negative [steps] turns counterclockwise.
  ///
  /// One clockwise turn maps the vector (q, r, s) from the centre to
  /// (-r, -s, -q): the three cube coordinates move one place and change sign.
  /// In axial form that is (q, r) to (-r, q + r).
  HexCoord rotated60(HexCoord center, int steps) {
    var dq = q - center.q;
    var dr = r - center.r;
    for (var turn = 0; turn < steps % 6; turn++) {
      final turnedQ = -dr;
      final turnedR = dq + dr;
      dq = turnedQ;
      dr = turnedR;
    }
    return HexCoord(center.q + dq, center.r + dr);
  }

  @override
  bool operator ==(Object other) =>
      other is HexCoord && other.q == q && other.r == r;

  @override
  int get hashCode => Object.hash(q, r);

  @override
  String toString() => 'HexCoord($q, $r)';
}
