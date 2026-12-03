import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../geometry/board_shape.dart';
import '../geometry/hex_axis.dart';
import '../geometry/hex_coord.dart';
import '../geometry/hex_line.dart';
import 'hex_iterator.dart';

/// Walks every line of a board shape along one axis.
///
/// Lines come in increasing order of the coordinate they share, and the cells
/// of each line in increasing order along it.
final class AxisLineIterator implements IHexIterator<HexLine> {
  AxisLineIterator(this._shape, this._axis);

  final IBoardShape _shape;
  final HexAxis _axis;

  late final List<HexLine> _lines = _linesOfShape();
  var _nextIndex = 0;

  @override
  bool hasNext() => _nextIndex < _lines.length;

  @override
  @useResult
  Optional<HexLine> next() =>
      hasNext() ? Optional.of(_lines[_nextIndex++]) : const Optional.empty();

  List<HexLine> _linesOfShape() {
    final cellsByLine = <int, List<HexCoord>>{};
    for (final coord in _shape.cells) {
      cellsByLine.putIfAbsent(_lineOf(coord), () => []).add(coord);
    }
    final lineIndexes = cellsByLine.keys.toList()..sort();
    return [
      for (final index in lineIndexes)
        HexLine(
          _axis,
          cellsByLine[index]!
            ..sort((a, b) => _positionOf(a).compareTo(_positionOf(b))),
        ),
    ];
  }

  /// The cube coordinate that every cell of the line shares.
  int _lineOf(HexCoord coord) => switch (_axis) {
    HexAxis.q => coord.q,
    HexAxis.r => coord.r,
    HexAxis.s => coord.s,
  };

  /// Where the cell sits along its line.
  int _positionOf(HexCoord coord) => switch (_axis) {
    HexAxis.q => coord.r,
    HexAxis.r => coord.q,
    HexAxis.s => coord.q,
  };
}
