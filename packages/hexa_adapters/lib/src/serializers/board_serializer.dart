import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/json_map.dart';

/// Writes a board as JSON and reads it back, whatever its cells hold. The
/// state serializers share it: each one only says how to write one cell.
///
/// Every cell of the board is written, also the empty ones, so the shape of
/// the board is saved with it:
/// `[{"q": 0, "r": 0, "holds": 2}, {"q": 1, "r": 0}]`.
final class BoardSerializer<TCell extends Object> {
  const BoardSerializer({required this._cellToJson, required this._readCell});

  final Object Function(TCell cell) _cellToJson;
  final Optional<TCell> Function(dynamic json) _readCell;

  /// [board] as JSON.
  List<JsonMap> toJson(HexBoard<TCell> board) {
    final cells = <JsonMap>[];
    final coords = board.cells();
    for (
      var next = coords.next();
      next is Present<HexCoord>;
      next = coords.next()
    ) {
      final coord = next.value;
      cells.add({
        'q': coord.q,
        'r': coord.r,
        if (board.cellAt(coord) case Present(value: final cell))
          'holds': _cellToJson(cell),
      });
    }
    return cells;
  }

  /// The board written in [json], or empty when it is not a board.
  @useResult
  Optional<HexBoard<TCell>> read(Iterable<dynamic> json) {
    final coords = <HexCoord>[];
    final pieces = <HexCoord, TCell>{};
    for (final item in json) {
      switch (item) {
        case {'q': final int q, 'r': final int r, 'holds': final holds}:
          switch (_readCell(holds)) {
            case Present(value: final cell):
              coords.add(HexCoord(q, r));
              pieces[HexCoord(q, r)] = cell;
            case Empty():
              return const Optional.empty();
          }
        case {'q': final int q, 'r': final int r}:
          coords.add(HexCoord(q, r));
        case _:
          return const Optional.empty();
      }
    }
    if (coords.isEmpty) {
      return const Optional.empty();
    }
    var board = HexBoard<TCell>.empty(FigureShape(coords));
    pieces.forEach((coord, cell) => board = board.put(coord, cell));
    return Optional.of(board);
  }
}
