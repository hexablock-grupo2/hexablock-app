import '../board_view.dart';
import '../game/game_view_model.dart';

/// One game of the suite as the screens see it (v0 `IPlayableVariant`).
///
/// [gameId], [hasLevels], [hasSavedGame] and [createGameViewModel] are the v0
/// signatures (with `String` ids until the engine's `GameId` exists).
/// [title] and [preview] are added in the same style because the home cards
/// of the statement mockups show the game name and a small board.
abstract interface class IPlayableVariant {
  String gameId();
  bool hasLevels();
  Future<bool> hasSavedGame();
  IGameViewModel createGameViewModel();

  /// Proper name shown on the play button (for example `HEXA LINES`).
  String title();

  /// Small board drawn on the home card.
  BoardView preview();
}
