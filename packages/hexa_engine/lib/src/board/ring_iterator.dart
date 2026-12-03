import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../geometry/board_shape.dart';
import '../geometry/hex_coord.dart';
import '../geometry/hex_direction.dart';
import 'hex_iterator.dart';

/// Walks the cells exactly [_radius] steps away from a centre that are inside
/// the board shape, clockwise from the east corner. Radius 0 gives the centre.
final class RingIterator implements IHexIterator<HexCoord> {
  /// Throws [ArgumentError] when [_radius] is negative.
  RingIterator(this._shape, this._center, this._radius) {
    if (_radius < 0) {
      throw ArgumentError.value(_radius, 'radius', 'must not be negative');
    }
  }

  final IBoardShape _shape;
  final HexCoord _center;
  final int _radius;

  late final List<HexCoord> _cells = [
    for (final coord in _ringCells())
      if (_shape.contains(coord)) coord,
  ];
  var _nextIndex = 0;

  @override
  bool hasNext() => _nextIndex < _cells.length;

  @override
  @useResult
  Optional<HexCoord> next() =>
      hasNext() ? Optional.of(_cells[_nextIndex++]) : const Optional.empty();

  /// The ring has six sides. The side that starts at the corner in direction
  /// i runs in direction i + 2, so starting at the east corner and following
  /// the sides in order walks the ring clockwise.
  Iterable<HexCoord> _ringCells() sync* {
    if (_radius == 0) {
      yield _center;
      return;
    }
    const directions = HexDirection.values;
    var coord = _center;
    for (var step = 0; step < _radius; step++) {
      coord = coord.neighbor(HexDirection.east);
    }
    for (var side = 0; side < directions.length; side++) {
      final along = directions[(side + 2) % directions.length];
      for (var step = 0; step < _radius; step++) {
        yield coord;
        coord = coord.neighbor(along);
      }
    }
  }
}
