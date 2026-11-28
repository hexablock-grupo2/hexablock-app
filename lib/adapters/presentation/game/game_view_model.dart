import '../common/app_error.dart';
import '../common/result.dart';
import '../observable_view_model.dart';
import 'game_screen_state.dart';

/// The 6 slide directions of a pointy-top board (Hexa Merge).
enum SwipeDirection { east, southEast, southWest, west, northWest, northEast }

/// What the player did on the board (v0 `BoardGesture`). Each variant turns
/// it into its own move type; the screen does not know move types.
sealed class BoardGesture {
  const BoardGesture();
}

final class TapCell extends BoardGesture {
  const TapCell(this.q, this.r);

  final int q;
  final int r;
}

final class SelectTrayItem extends BoardGesture {
  const SelectTrayItem(this.index);

  final int index;
}

final class Swipe extends BoardGesture {
  const Swipe(this.direction);

  final SwipeDirection direction;
}

/// Game screen view model, one interface for every variant, with the v0
/// `IGameViewModel` signatures: every player action returns the new screen
/// state, or an [AppError] when it is not possible. Level ids are `String`
/// until the engine's `LevelId` exists (ADR-0004 update).
///
/// It is also an [IObservableViewModel], only for changes that no player
/// action causes, such as the timer: on a notification the screen reads
/// [state].
abstract interface class IGameViewModel implements IObservableViewModel {
  /// Current state, for changes reported through notifications.
  GameScreenState get state;

  /// Starts a new game; [levelId] is null for endless variants. Also used to
  /// restart from the pause menu.
  Future<Result<GameScreenState, AppError>> start(String? levelId);

  /// Resumes the saved game, if there is one.
  Future<Result<GameScreenState, AppError>> continueGame();
  Future<Result<GameScreenState, AppError>> play(BoardGesture gesture);
  Future<Result<GameScreenState, AppError>> undo();
  Future<Result<GameScreenState, AppError>> redo();
  Future<Result<GameScreenState, AppError>> pause();
  Future<Result<GameScreenState, AppError>> resume();
}

/// Error codes of [IGameViewModel] failures.
abstract final class GameErrorCodes {
  static const String moveRejected = 'move-rejected';
  static const String nothingToUndo = 'nothing-to-undo';
  static const String nothingToRedo = 'nothing-to-redo';
  static const String noSavedGame = 'no-saved-game';
}

/// Creates the view model of a game of [variantId]; the level is chosen when
/// the game starts.
typedef GameViewModelFactory = IGameViewModel Function(String variantId);
