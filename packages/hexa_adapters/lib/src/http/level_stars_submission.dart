import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../dtos/result_submission_dto.dart';
import 'leaderboard_submission.dart';

/// The submission of a game of levels that ranks by stars (Hexa Fit): the
/// stars of each completed level, as a victory.
///
/// The API takes a victory with a level and its stars, and **never a
/// score**: any number, even 0, is refused. The points of a level stay on the
/// device (and in the progress), so the result has none.
final class LevelStarsSubmission implements ILeaderboardSubmission {
  const LevelStarsSubmission();

  @override
  List<ResultSubmissionDto> resultsOf(PlayerProgress progress) {
    final levels = progress.levels().entries.toList()
      ..sort((a, b) => a.key.value.compareTo(b.key.value));
    return [
      for (final MapEntry(key: level, value: won) in levels)
        if (won.completed)
          ResultSubmissionDto(
            gameId: progress.gameId.value,
            levelId: Optional.of(level.value),
            outcome: GameOutcome.victory,
            score: const Optional.empty(),
            stars: Optional.of(won.stars),
          ),
    ];
  }
}
