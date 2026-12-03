import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/tile_color.dart';
import 'colored_piece.dart';
import 'line_cleared.dart';
import 'lines_state.dart';
import 'piece_placed.dart';
import 'place_piece.dart';

/// The rules of Hexa Lines (§1.1), as the four steps of the turn template:
///
/// - **validate:** the piece must be in the tray and fit completely on free
///   cells (no gravity);
/// - **apply:** its cells take the piece's colour and it leaves the tray;
/// - **resolve:** every full line on the three axes is removed, all at
///   once; when the tray is empty, a new one comes;
/// - **evaluate:** the game is lost when no tray piece fits anywhere. It is
///   endless: there is no victory.
final class LinesRules
    extends GameRulesTemplate<TileColor, PlacePiece, LinesState> {
  LinesRules({required this._shape, required this._pieces});

  /// Why a move is refused: there is no piece at that tray position.
  static const RejectionReason noSuchPiece = RejectionReason('no-such-piece');

  /// Why a move is refused: the piece would leave the board or cover a
  /// filled cell.
  static const RejectionReason pieceDoesNotFit = RejectionReason(
    'piece-does-not-fit',
  );

  /// The statement's tray: three pieces.
  static const int _traySize = 3;

  final BoardShape _shape;
  final IPieceSource<ColoredPiece> _pieces;

  /// An empty board and a full tray.
  @override
  LinesState initialState() =>
      LinesState(HexBoard<TileColor>.empty(_shape), _newTray(), streak: 0);

  @override
  @protected
  Result<void, RejectionReason> validate(LinesState state, PlacePiece move) {
    if (move.trayIndex < 0 || move.trayIndex >= state.tray.length) {
      return const Failure(noSuchPiece);
    }
    return _fits(state.board(), state.tray[move.trayIndex].shape, move.anchor)
        ? const Success(null)
        : const Failure(pieceDoesNotFit);
  }

  @override
  @protected
  StateChange<LinesState> apply(
    LinesState state,
    PlacePiece move,
    Duration elapsed,
  ) {
    final piece = state.tray[move.trayIndex];
    final cells = piece.shape.placedAt(move.anchor);
    var board = state.board();
    for (final cell in cells) {
      board = board.put(cell, piece.color);
    }
    final tray = [...state.tray]..removeAt(move.trayIndex);
    return StateChange(LinesState(board, tray, streak: state.streak), [
      PiecePlaced(cells.length),
    ]);
  }

  /// All full lines are found first and removed together: removing them one
  /// by one would break a second line that shares a cell with the first.
  @override
  @protected
  StateChange<LinesState> resolve(LinesState state) {
    final board = state.board();
    final full = [
      for (final axis in HexAxis.values)
        ..._linesOf(
          board,
          axis,
        ).where((line) => !line.cells.any(board.isEmptyAt)),
    ];
    final cleared = {for (final line in full) ...line.cells};
    var next = board;
    for (final cell in cleared) {
      next = next.clear(cell);
    }
    return StateChange(
      LinesState(
        next,
        state.tray.isEmpty ? _newTray() : state.tray,
        streak: full.isEmpty ? 0 : state.streak + 1,
      ),
      [if (full.isNotEmpty) LineCleared(full, cleared.length)],
    );
  }

  @override
  @protected
  GameOutcome evaluate(LinesState state) =>
      state.tray.any((piece) => _fitsSomewhere(state.board(), piece.shape))
      ? GameOutcome.inProgress
      : GameOutcome.defeat;

  List<ColoredPiece> _newTray() => [
    for (var i = 0; i < _traySize; i++)
      if (_pieces.next() case Present(:final value)) value,
  ];

  /// Every cell of the piece is on the board and empty: `isEmptyAt` is
  /// `false` outside the board.
  static bool _fits(HexBoard<TileColor> board, Piece piece, HexCoord anchor) =>
      piece.placedAt(anchor).every(board.isEmptyAt);

  /// Tries every way of putting one of the piece's cells on each empty cell.
  static bool _fitsSomewhere(HexBoard<TileColor> board, Piece piece) {
    final offsets = piece.placedAt(HexCoord.origin);
    for (final empty in _cellsOf(board).where(board.isEmptyAt)) {
      for (final offset in offsets) {
        final anchor = HexCoord(empty.q - offset.q, empty.r - offset.r);
        if (_fits(board, piece, anchor)) {
          return true;
        }
      }
    }
    return false;
  }

  static List<HexLine> _linesOf(HexBoard<TileColor> board, HexAxis axis) {
    final lines = <HexLine>[];
    final walk = board.linesAlong(axis);
    for (var next = walk.next(); next is Present<HexLine>; next = walk.next()) {
      lines.add(next.value);
    }
    return lines;
  }

  /// Every cell of the board: the lines along one axis cover all of them.
  static List<HexCoord> _cellsOf(HexBoard<TileColor> board) => [
    for (final line in _linesOf(board, HexAxis.q)) ...line.cells,
  ];
}
