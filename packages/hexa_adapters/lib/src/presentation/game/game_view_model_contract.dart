import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../observable_view_model.dart';
import '../views/board_gesture.dart';
import '../views/game_screen_state.dart';
import '../views/idle_hint.dart';

/// The view model of the single game screen, the same for every variant.
///
/// Every action updates [state], notifies the listeners and also answers the
/// new state, or the failure, so the screen can react to it once.
abstract interface class IGameViewModel implements IObservable {
  GameScreenState get state;

  /// Starts a new game of [level], or the endless game when it is empty. It
  /// replaces the saved game.
  Future<Result<GameScreenState, AppError>> start(Optional<LevelId> level);

  /// Loads the saved game. It fails with `no-active-game` when there is none,
  /// and with `unreadable-data` when it is saved but cannot be read.
  Future<Result<GameScreenState, AppError>> continueGame();

  /// Plays the move that [gesture] means. It fails with `gesture-ignored`
  /// when the gesture is not a move of this variant.
  Future<Result<GameScreenState, AppError>> play(BoardGesture gesture);

  Future<Result<GameScreenState, AppError>> undo();

  Future<Result<GameScreenState, AppError>> redo();

  Future<Result<GameScreenState, AppError>> pause();

  Future<Result<GameScreenState, AppError>> resume();

  /// Picks the tray item at [index] to place next, or clears the choice when
  /// it is empty.
  void selectTrayItem(Optional<int> index);

  /// What to suggest to a player who has not touched the game for a while.
  /// It is worked out when asked, and is [IdleHint.none] while an action
  /// runs, when the game is paused or over, or when the variant has no hint.
  IdleHint idleHint();

  /// Drops every listener.
  void dispose();
}
