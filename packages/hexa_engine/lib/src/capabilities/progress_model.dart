import '../session/game_result.dart';
import '../shared/player_progress.dart';

/// How a finished game changes the player's progress (Strategy): a best
/// score for the endless variants, completed levels with stars for the
/// others.
abstract interface class IProgressModel {
  PlayerProgress record(PlayerProgress progress, GameResult result);
}
