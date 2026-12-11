import 'package:hexa_common/hexa_common.dart';

import '../board/hex_board.dart';
import '../contracts/mergeable.dart';
import '../geometry/hex_axis.dart';
import '../geometry/hex_direction.dart';
import '../geometry/hex_line.dart';
import 'cell_merge.dart';
import 'cell_slide.dart';
import 'slide_outcome.dart';

/// Slides every cell of a board towards one of the six directions, merging
/// equal neighbours on the way (the move of Hexa Merge, or of any variant
/// whose cells can merge).
///
/// Bounded generic: `TCell extends IMergeable<TCell>`, so the slider can ask
/// two cells whether they merge and get a cell of the same type back,
/// without knowing which cell it is.
///
/// Rules of one slide, line by line along the direction:
/// - cells move as far as they can towards the destination edge;
/// - two equal cells that meet merge into one;
/// - a cell merges at most once per slide, and the pair closest to the
///   destination edge merges first (2 2 2 → 4 2, not 2 4).
///
/// It walks the board with its lines (Iterator), so it works for any board
/// without holes, such as a hexagon.
final class MergeSlider<TCell extends IMergeable<TCell>> {
  const MergeSlider();

  SlideOutcome<TCell> slide(HexBoard<TCell> board, HexDirection direction) {
    final (axis, towardsLineEnd) = _linesFor(direction);
    var result = board;
    final merges = <CellMerge<TCell>>[];
    final moves = <CellSlide>[];
    var changed = false;

    final lines = board.linesAlong(axis);
    for (
      var next = lines.next();
      next is Present<HexLine>;
      next = lines.next()
    ) {
      // The destination edge first, so packing goes from index 0 upwards.
      final cells = towardsLineEnd
          ? next.value.cells.reversed.toList()
          : next.value.cells;
      final occupied = <int>[];
      final tiles = <TCell>[];
      for (var i = 0; i < cells.length; i++) {
        if (board.cellAt(cells[i]) case Present(:final value)) {
          occupied.add(i);
          tiles.add(value);
        }
      }

      final packed = <TCell>[];
      var i = 0;
      while (i < tiles.length) {
        final to = cells[packed.length];
        moves.add(CellSlide(cells[occupied[i]], to));
        if (i + 1 < tiles.length && tiles[i].canMergeWith(tiles[i + 1])) {
          final merged = tiles[i].mergeWith(tiles[i + 1]);
          moves.add(CellSlide(cells[occupied[i + 1]], to));
          merges.add(CellMerge(to, merged));
          packed.add(merged);
          i += 2;
        } else {
          packed.add(tiles[i]);
          i += 1;
        }
      }

      changed = changed || packed.length < tiles.length || _moved(occupied);
      for (var p = 0; p < cells.length; p++) {
        result = p < packed.length
            ? result.put(cells[p], packed[p])
            : result.clear(cells[p]);
      }
    }
    return SlideOutcome(result, merges, moves: moves, changed: changed);
  }

  /// Which lines a direction moves along, and whether it moves towards the
  /// end of each line as `HexBoard.linesAlong` orders it: along `r` the
  /// cells go by increasing `q`, along `q` by increasing `r`, and along `s`
  /// by increasing `q`.
  static (HexAxis, bool) _linesFor(HexDirection direction) =>
      switch (direction) {
        HexDirection.east => (HexAxis.r, true),
        HexDirection.west => (HexAxis.r, false),
        HexDirection.southEast => (HexAxis.q, true),
        HexDirection.northWest => (HexAxis.q, false),
        HexDirection.northEast => (HexAxis.s, true),
        HexDirection.southWest => (HexAxis.s, false),
      };

  /// Whether the occupied cells were not already packed against the edge.
  static bool _moved(List<int> occupied) {
    for (var i = 0; i < occupied.length; i++) {
      if (occupied[i] != i) {
        return true;
      }
    }
    return false;
  }
}
