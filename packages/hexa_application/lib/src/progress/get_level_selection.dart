import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// Query: the levels of a game, each one with whether it is unlocked and
/// what the player won in it.
@immutable
final class GetLevelSelection {
  const GetLevelSelection(this.gameId);

  /// The game.
  final GameId gameId;
}
