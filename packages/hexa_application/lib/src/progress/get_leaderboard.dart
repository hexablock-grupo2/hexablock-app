import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// Query: the best entries of a leaderboard.
@immutable
final class GetLeaderboard {
  const GetLeaderboard({
    required this.gameId,
    required this.level,
    required this.limit,
  });

  /// The game.
  final GameId gameId;

  /// The level, or empty for the endless game.
  final Optional<LevelId> level;

  /// How many entries, at most.
  final int limit;
}
