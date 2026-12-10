import 'package:flutter/foundation.dart' show immutable;
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// How the game screen gets its game when it opens.
@immutable
sealed class GameLaunch {
  const GameLaunch();
}

/// Starts a new game of [level], or the endless game when it is empty.
final class StartNewGame extends GameLaunch {
  const StartNewGame(this.level);

  final Optional<LevelId> level;
}

/// Loads the saved game.
final class ContinueSavedGame extends GameLaunch {
  const ContinueSavedGame();
}

/// Shows the game the view model is already running, for example the one the
/// result screen just started.
final class ShowRunningGame extends GameLaunch {
  const ShowRunningGame();
}
