import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// Takes every element of [iterator] until the walk is over.
List<T> drain<T extends Object>(IHexIterator<T> iterator) {
  final taken = <T>[];
  for (var next = iterator.next(); next is Present<T>; next = iterator.next()) {
    taken.add(next.value);
  }
  return taken;
}

/// A hexagon board of [radius] with [cells] on it.
HexBoard<T> boardWith<T extends Object>(int radius, Map<HexCoord, T> cells) {
  var board = HexBoard<T>.empty(HexagonShape(radius));
  cells.forEach((at, cell) => board = board.put(at, cell));
  return board;
}

/// What a board holds, as a map from coordinate to cell.
Map<HexCoord, T> contentsOf<T extends Object>(HexBoard<T> board) => {
  for (final at in drain(board.cells()))
    if (board.cellAt(at) case Present(:final value)) at: value,
};
