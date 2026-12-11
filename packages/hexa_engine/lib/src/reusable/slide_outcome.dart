import '../board/hex_board.dart';
import 'cell_merge.dart';
import 'cell_slide.dart';

/// What a slide did: the board after it, where every cell went, every merge,
/// and whether anything moved at all.
final class SlideOutcome<TCell extends Object> {
  SlideOutcome(
    this.board,
    Iterable<CellMerge<TCell>> merges, {
    required Iterable<CellSlide> moves,
    required this.changed,
  }) : merges = List.unmodifiable(merges),
       moves = List.unmodifiable(moves);

  final HexBoard<TCell> board;
  final List<CellMerge<TCell>> merges;

  /// Where each cell went, also the ones that stayed. Two cells that merged
  /// end on the same place.
  final List<CellSlide> moves;

  /// Whether any cell moved or merged. A slide that changes nothing is not a
  /// valid move.
  final bool changed;
}
