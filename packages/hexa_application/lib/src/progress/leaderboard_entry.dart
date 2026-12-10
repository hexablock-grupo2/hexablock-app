import 'package:meta/meta.dart';

/// One row of a leaderboard.
@immutable
final class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.player,
    required this.score,
  });

  /// Position, from 1.
  final int rank;

  /// The player's username.
  final String player;

  /// The value the leaderboard ranks by: points, or stars when the game
  /// ranks by stars. Which one it is comes from the variant's descriptor.
  final int score;

  @override
  bool operator ==(Object other) =>
      other is LeaderboardEntry &&
      other.rank == rank &&
      other.player == player &&
      other.score == score;

  @override
  int get hashCode => Object.hash(rank, player, score);

  @override
  String toString() => 'LeaderboardEntry($rank, $player, $score)';
}
