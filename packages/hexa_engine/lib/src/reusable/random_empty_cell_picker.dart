import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../board/hex_board.dart';
import '../capabilities/random_source.dart';
import '../geometry/hex_coord.dart';

/// Picks one of a board's empty cells at random: where a new piece appears
/// in a variant that adds pieces by itself (Hexa Merge's new tile, or any
/// future variant that does the same).
///
/// It works for any board, whatever its cells hold, so no variant has to
/// write it again.
final class RandomEmptyCellPicker {
  const RandomEmptyCellPicker();

  /// A random empty cell of [board], or empty when the board is full.
  ///
  /// The empty cells are collected walking the board's cells, always in the
  /// same order, so the same random numbers always pick the same cell.
  @useResult
  Optional<HexCoord> pick<TCell extends Object>(
    HexBoard<TCell> board,
    IRandomSource random,
  ) {
    final empty = <HexCoord>[];
    final cells = board.cells();
    for (
      var next = cells.next();
      next is Present<HexCoord>;
      next = cells.next()
    ) {
      if (board.isEmptyAt(next.value)) {
        empty.add(next.value);
      }
    }
    return empty.isEmpty
        ? const Optional.empty()
        : Optional.of(empty[random.nextInt(empty.length)]);
  }
}
