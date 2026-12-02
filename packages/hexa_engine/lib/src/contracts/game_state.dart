import '../board/hex_board.dart';

/// The state of a game at one moment. Each variant has its own state, and
/// every state has a board.
///
/// This is what the bound `TState extends IGameState<TCell>` promises to the
/// engine: whatever the variant, it can always ask a state for its board.
abstract interface class IGameState<TCell extends Object> {
  HexBoard<TCell> board();
}
