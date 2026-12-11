import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';

import '../mappers/gesture_to_move_mapper.dart';
import '../views/allowed_gestures.dart';
import '../views/board_gesture.dart';
import '../views/board_view.dart';
import '../views/panel_view.dart';

/// Asks the game which gestures it would accept on the board being shown,
/// for any variant: the gesture mapper says which ones are moves, and the
/// rules say which moves are allowed.
final class GestureCheck<TMove extends Object, TState> {
  const GestureCheck(this._checkMoves, this._gestures);

  final IQueryService<CheckMoves<TMove>, List<bool>> _checkMoves;
  final IGestureToMoveMapper<TMove, TState> _gestures;

  /// What the game would say to every way of placing an item of [tray] on
  /// [board], and to the six swipes. If the question fails, every answer is
  /// unknown: the player can still play.
  Future<AllowedGestures> ask(
    BoardView board,
    TrayView tray,
    TState state,
  ) async {
    try {
      final moves = <BoardGesture, TMove>{};
      for (final gesture in _gesturesOn(board, tray)) {
        if (_gestures.toMove(gesture, state) case Present(value: final move)) {
          moves[gesture] = move;
        }
      }
      if (moves.isEmpty) {
        return const AllowedGestures();
      }
      return switch (await _checkMoves.execute(
        CheckMoves(moves.values.toList()),
      )) {
        Success(value: final answers) => _sorted(moves.keys.toList(), answers),
        Failure() => const AllowedGestures(),
      };
    } catch (_) {
      return const AllowedGestures();
    }
  }

  /// The six swipes, and every item at every anchor that puts at least one
  /// of its cells on the board. The anchor itself may be off the board,
  /// because a shape need not have a cell there.
  static Set<BoardGesture> _gesturesOn(BoardView board, TrayView tray) => {
    for (var n = 0; n < 6; n++) Swipe.sixth(n),
    for (var i = 0; i < tray.items.length; i++)
      for (final cell in board.cells)
        for (final part in tray.items[i].shape.cells)
          PlaceTrayItem(i, cell.q - part.q, cell.r - part.r),
  };

  static AllowedGestures _sorted(
    List<BoardGesture> gestures,
    List<bool> answers,
  ) {
    final allowed = <BoardGesture>{};
    final refused = <BoardGesture>{};
    for (var i = 0; i < gestures.length; i++) {
      (answers[i] ? allowed : refused).add(gestures[i]);
    }
    return AllowedGestures(allowed: allowed, refused: refused);
  }
}
