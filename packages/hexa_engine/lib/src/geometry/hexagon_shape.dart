import 'dart:math' as math;

import 'board_shape.dart';
import 'hex_coord.dart';

/// A regular hexagon centred on the origin: every cell at most [radius] steps
/// away from it. Radius 2 has 19 cells (Hexa Merge, Hexa Sort) and radius 4
/// has 61 (Hexa Lines).
final class HexagonShape implements IBoardShape {
  /// Throws [ArgumentError] when [radius] is negative.
  HexagonShape(this._radius) {
    if (_radius < 0) {
      throw ArgumentError.value(_radius, 'radius', 'must not be negative');
    }
  }

  final int _radius;

  @override
  late final Set<HexCoord> cells = Set.unmodifiable(_generateCells());

  @override
  bool contains(HexCoord coord) => coord.distanceTo(HexCoord.origin) <= _radius;

  Iterable<HexCoord> _generateCells() sync* {
    for (var q = -_radius; q <= _radius; q++) {
      final firstR = math.max(-_radius, -q - _radius);
      final lastR = math.min(_radius, -q + _radius);
      for (var r = firstR; r <= lastR; r++) {
        yield HexCoord(q, r);
      }
    }
  }
}
