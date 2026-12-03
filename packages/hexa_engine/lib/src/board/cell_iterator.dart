import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../geometry/board_shape.dart';
import '../geometry/hex_coord.dart';
import 'hex_iterator.dart';

/// Walks every cell of a board shape, always in the same order: by `q`,
/// then by `r`. The same order every time makes games repeatable.
final class CellIterator implements IHexIterator<HexCoord> {
  CellIterator(this._shape);

  final IBoardShape _shape;

  late final List<HexCoord> _cells = _shape.cells.toList()
    ..sort((a, b) => a.q != b.q ? a.q.compareTo(b.q) : a.r.compareTo(b.r));
  var _nextIndex = 0;

  @override
  bool hasNext() => _nextIndex < _cells.length;

  @override
  @useResult
  Optional<HexCoord> next() =>
      hasNext() ? Optional.of(_cells[_nextIndex++]) : const Optional.empty();
}
