import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/json_support.dart';

/// One row of `GET /leaderboards/{gameId}` as the server writes it (DTO).
///
/// Every row has both `score` and `stars`, and exactly one of them has a
/// value: the one the board ranks by. Hexa Fit ranks by stars, so its rows
/// have no score.
@immutable
final class LeaderboardEntryDto {
  const LeaderboardEntryDto._({
    required this.rank,
    required this.player,
    required this.value,
  });

  final int rank;
  final String player;

  /// The score, or the stars when the row has no score.
  final int value;

  /// The row written in [json], or empty when it is not one: it needs a rank,
  /// a player, and a score or stars.
  @useResult
  static Optional<LeaderboardEntryDto> read(dynamic json) {
    if (json case {'rank': final int rank, 'player': final String player}) {
      final map = json as Map<String, dynamic>;
      if (isMissingOr<int>(map, 'score') && isMissingOr<int>(map, 'stars')) {
        final score = readOptionalField<int>(map, 'score');
        final stars = readOptionalField<int>(map, 'stars');
        final value = switch ((score, stars)) {
          (Present(value: final points), _) => Optional.of(points),
          (_, Present(value: final count)) => Optional.of(count),
          _ => const Optional<int>.empty(),
        };
        if (value case Present(value: final chosen)) {
          return Optional.of(
            LeaderboardEntryDto._(rank: rank, player: player, value: chosen),
          );
        }
      }
    }
    return const Optional.empty();
  }

  /// The row as layer 2 knows it.
  LeaderboardEntry toEntry() =>
      LeaderboardEntry(rank: rank, player: player, score: value);
}
