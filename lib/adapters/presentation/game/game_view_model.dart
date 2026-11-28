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

/// Game screen view model, one interface for every variant (v0
/// `IGameViewModel`). Follows the project's view model style: a [state]
/// getter plus notifications, and commands that return nothing.
abstract interface class IGameViewModel implements IObservableViewModel {
  GameScreenState get state;

  Future<void> start();
  Future<void> play(BoardGesture gesture);
  Future<void> undo();
  Future<void> redo();
  Future<void> pause();
  Future<void> resume();
  Future<void> restart();
}

/// Creates the view model of a game; [levelId] is null for endless variants.
typedef GameViewModelFactory = IGameViewModel Function(
  String variantId,
  String? levelId,
);
