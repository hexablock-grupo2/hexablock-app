import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../dtos/result_submission_dto.dart';
import 'leaderboard_submission.dart';

/// The submission of a game without levels (Hexa Lines, Hexa Merge): its best
/// score, as a finished game.
///
/// The progress only holds finished games, so an unfinished one is never
/// sent. The API takes a finished endless game as a `defeat` with a score,
/// and no level and no stars.
final class EndlessScoreSubmission implements ILeaderboardSubmission {
  const EndlessScoreSubmission();

  @override
  List<ResultSubmissionDto> resultsOf(PlayerProgress progress) => [
    if (progress.bestScore case Present(value: final best))
      ResultSubmissionDto(
        gameId: progress.gameId.value,
        levelId: const Optional.empty(),
        outcome: GameOutcome.defeat,
        score: Optional.of(best.points),
        stars: const Optional.empty(),
      ),
  ];
}
