import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/app_error.dart';
import 'leaderboard_entry.dart';

/// Output port to the leaderboards on the server (Gateway).
abstract interface class ILeaderboardGateway {
  /// The best [limit] entries of [gameId]: of [level], or of the endless
  /// game when [level] is empty.
  @useResult
  Future<Result<List<LeaderboardEntry>, AppError>> top(
    GameId gameId,
    Optional<LevelId> level,
    int limit,
  );

  /// Sends the best results in [progress]: the endless game's score and
  /// each completed level's score or stars, whichever the game's leaderboard
  /// ranks by. A result that did not improve since it was last sent is not
  /// sent again.
  @useResult
  Future<Result<void, AppError>> submit(PlayerProgress progress);
}
