import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import 'fit_level.dart';
import 'fit_move.dart';
import 'fit_piece.dart';
import 'fit_piece_placed.dart';
import 'fit_piece_removed.dart';
import 'fit_piece_turned.dart';
import 'fit_state.dart';
import 'piece_id.dart';

/// The rules of Hexa Fit (§1.2), as steps of the turn template:
///
/// - **validate:** a piece is placed only where it fits completely inside
///   the figure, on free cells; it is removed only if it is on the figure;
///   it is turned only while it is off the figure;
/// - **apply:** place it as it is turned now, take it off, or turn it one
///   step;
/// - **resolve:** nothing: Hexa Fit has no chain reaction, so it keeps the
///   template's default;
/// - **evaluate:** victory when the figure is completely covered. There is
///   no defeat: the player can take pieces off and try again.
final class FitRules extends GameRulesTemplate<PieceId, FitMove, FitState> {
  FitRules({required this._level, required this._pieces});

  /// Why a move is refused: the level has no piece with that id.
  static const RejectionReason unknownPiece = RejectionReason('unknown-piece');

  /// Why a move is refused: the piece is on the figure. It cannot be placed
  /// again, nor turned until it is taken off.
  static const RejectionReason pieceAlreadyPlaced = RejectionReason(
    'piece-already-placed',
  );

  /// Why a move is refused: the piece is not on the figure.
  static const RejectionReason pieceNotPlaced = RejectionReason(
    'piece-not-placed',
  );

  /// Why a move is refused: the piece would leave the figure or cover
  /// another piece.
  static const RejectionReason pieceDoesNotFit = RejectionReason(
    'piece-does-not-fit',
  );

  final FitLevel _level;
  final IPieceSource<FitPiece> _pieces;

  /// The empty figure and every piece of the level, taken from the level's
  /// piece source. The engine calls it once, when the game starts: a fixed
  /// source gives its pieces only once.
  @override
  FitState initialState() {
    final pieces = <FitPiece>[];
    for (
      var next = _pieces.next();
      next is Present<FitPiece>;
      next = _pieces.next()
    ) {
      pieces.add(next.value);
    }
    return FitState(HexBoard<PieceId>.empty(_level.figure), pieces: pieces);
  }

  @override
  @protected
  Result<void, RejectionReason> validate(FitState state, FitMove move) {
    switch (_pieceOf(state, move.piece)) {
      case Empty():
        return const Failure(unknownPiece);
      case Present(value: final piece):
        final placed = state.isPlaced(piece.id);
        return switch (move) {
          PlaceFitPiece(:final anchor) =>
            placed
                ? const Failure(pieceAlreadyPlaced)
                : piece.shape.placedAt(anchor).every(state.board().isEmptyAt)
                ? const Success(null)
                : const Failure(pieceDoesNotFit),
          RemoveFitPiece() =>
            placed ? const Success(null) : const Failure(pieceNotPlaced),
          RotateFitPiece() =>
            placed ? const Failure(pieceAlreadyPlaced) : const Success(null),
        };
    }
  }

  @override
  @protected
  StateChange<FitState> apply(FitState state, FitMove move, Duration elapsed) {
    switch (move) {
      case PlaceFitPiece(:final piece, :final anchor):
        if (_pieceOf(state, piece) case Present(value: final found)) {
          var board = state.board();
          for (final cell in found.shape.placedAt(anchor)) {
            board = board.put(cell, piece);
          }
          return StateChange(FitState(board, pieces: state.pieces), [
            FitPiecePlaced(piece),
          ]);
        }
        return StateChange(state);
      case RemoveFitPiece(:final piece):
        var board = state.board();
        final cells = board.cells();
        for (
          var next = cells.next();
          next is Present<HexCoord>;
          next = cells.next()
        ) {
          if (board.cellAt(next.value) == Optional.of(piece)) {
            board = board.clear(next.value);
          }
        }
        return StateChange(FitState(board, pieces: state.pieces), [
          FitPieceRemoved(piece),
        ]);
      case RotateFitPiece(:final piece, :final direction):
        return StateChange(
          FitState(
            state.board(),
            pieces: [
              for (final each in state.pieces)
                each.id == piece ? each.rotated(direction) : each,
            ],
          ),
          [FitPieceTurned(piece)],
        );
    }
  }

  /// Victory when no cell of the figure is left empty: the walk stops at
  /// the first empty cell.
  @override
  @protected
  GameOutcome evaluate(FitState state) {
    final board = state.board();
    final cells = board.cells();
    for (
      var next = cells.next();
      next is Present<HexCoord>;
      next = cells.next()
    ) {
      if (board.isEmptyAt(next.value)) {
        return GameOutcome.inProgress;
      }
    }
    return GameOutcome.victory;
  }

  static Optional<FitPiece> _pieceOf(FitState state, PieceId id) {
    for (final piece in state.pieces) {
      if (piece.id == id) {
        return Optional.of(piece);
      }
    }
    return const Optional.empty();
  }
}
