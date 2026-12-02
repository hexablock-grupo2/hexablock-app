import '../board/hex_board.dart';
import 'cell_merge.dart';

/// What a slide did: the board after it, every merge, and whether anything
/// moved at all.
final class SlideOutcome<TCell extends Object> {
  SlideOutcome(
    this.board,
    Iterable<CellMerge<TCell>> merges, {
    required this.changed,
  }) : merges = List.unmodifiable(merges);

  final HexBoard<TCell> board;
  final List<CellMerge<TCell>> merges;

  /// Whether any cell moved or merged. A slide that changes nothing is not a
  /// valid move.
  final bool changed;
}
