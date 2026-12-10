import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// One finished game or level sent to a leaderboard, with the fields of
/// `POST /leaderboards/{gameId}/results` (DTO).
@immutable
final class ResultSubmissionDto {
  const ResultSubmissionDto({
    required this.gameId,
    required this.levelId,
    required this.outcome,
    required this.score,
    required this.stars,
  });

  final String gameId;

  /// Empty for the endless games.
  final Optional<String> levelId;

  /// `victory` or `defeat`.
  final String outcome;

  /// Empty for the games that rank by stars.
  final Optional<int> score;

  /// Empty for the games that rank by points.
  final Optional<int> stars;
}
