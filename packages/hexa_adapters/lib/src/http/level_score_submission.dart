import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../dtos/result_submission_dto.dart';
import 'leaderboard_submission.dart';

/// The submission of a game of levels that ranks by points (Hexa Sort): the
/// best score of each completed level, as a victory.
///
/// The API takes a victory with a level and a score, and no stars. A level
/// that was not completed, or has no score, is not sent.
final class LevelScoreSubmission implements ILeaderboardSubmission {
  const LevelScoreSubmission();

  @override
  List<ResultSubmissionDto> resultsOf(PlayerProgress progress) {
    final levels = progress.levels().entries.toList()
      ..sort((a, b) => a.key.value.compareTo(b.key.value));
    return [
      for (final MapEntry(key: level, value: won) in levels)
        if (won.completed)
          if (won.best case Present(value: final best))
            ResultSubmissionDto(
              gameId: progress.gameId.value,
              levelId: Optional.of(level.value),
              outcome: GameOutcome.victory,
              score: Optional.of(best.points),
              stars: const Optional.empty(),
            ),
    ];
  }
}
