import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../geometry/board_shape.dart';
import '../geometry/hex_coord.dart';
import '../geometry/hex_direction.dart';
import 'hex_iterator.dart';

/// Walks the neighbours of a cell that are inside the board shape, clockwise
/// from the east.
final class NeighborIterator implements IHexIterator<HexCoord> {
  NeighborIterator(this._shape, this._center);

  final IBoardShape _shape;
  final HexCoord _center;

  var _directionIndex = 0;

  @override
  bool hasNext() {
    const directions = HexDirection.values;
    while (_directionIndex < directions.length &&
        !_shape.contains(_center.neighbor(directions[_directionIndex]))) {
      _directionIndex++;
    }
    return _directionIndex < directions.length;
  }

  @override
  @useResult
  Optional<HexCoord> next() => hasNext()
      ? Optional.of(_center.neighbor(HexDirection.values[_directionIndex++]))
      : const Optional.empty();
}
