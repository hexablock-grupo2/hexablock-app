import 'package:hexa_engine/hexa_engine.dart';

import 'color_stack.dart';

/// A Hexa Sort game at one moment. Immutable.
final class SortState implements IGameState<ColorStack> {
  const SortState(
    this._board, {
    required this.next,
    required this.goalsDone,
    required this.goalsTarget,
  });

  final HexBoard<ColorStack> _board;

  /// The stack the tray offers for the next move.
  final ColorStack next;

  /// How many stacks of one colour have been completed and removed.
  final int goalsDone;

  /// How many the level asks for to win.
  final int goalsTarget;

  @override
  HexBoard<ColorStack> board() => _board;
}
