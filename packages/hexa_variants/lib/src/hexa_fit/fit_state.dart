import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'fit_piece.dart';
import 'piece_id.dart';

/// A Hexa Fit game at one moment: the figure and the level's pieces, each
/// turned as it is now. Immutable.
///
/// It does not keep a separate list of the placed pieces: the board already
/// knows which piece covers each cell, so there is one place to look.
final class FitState implements IGameState<PieceId> {
  FitState(this._board, {required Iterable<FitPiece> pieces})
    : pieces = List.unmodifiable(pieces);

  final HexBoard<PieceId> _board;

  /// Every piece of the level, placed or not, turned as it is now.
  final List<FitPiece> pieces;

  @override
  HexBoard<PieceId> board() => _board;

  /// Whether [piece] is on the figure.
  bool isPlaced(PieceId piece) => _placed.contains(piece);

  /// The pieces on the board, read from it only once, the first time they
  /// are asked for: the state never changes.
  late final Set<PieceId> _placed = _piecesOnBoard();

  Set<PieceId> _piecesOnBoard() {
    final placed = <PieceId>{};
    final cells = _board.cells();
    for (
      var next = cells.next();
      next is Present<HexCoord>;
      next = cells.next()
    ) {
      if (_board.cellAt(next.value) case Present(value: final piece)) {
        placed.add(piece);
      }
    }
    return placed;
  }
}
