import 'package:hexa_common/hexa_common.dart';

import '../capabilities/progress_model.dart';
import '../session/game_result.dart';
import '../shared/player_progress.dart';
import '../shared/score.dart';

/// Progress of the endless variants (Hexa Lines, Hexa Merge): only the best
/// score counts. A game ends in defeat, and its score still counts. A game
/// without points changes nothing.
final class HighScoreProgressModel implements IProgressModel {
  const HighScoreProgressModel();

  /// Throws [ArgumentError] when [result] belongs to another variant than
  /// [progress]: mixing them would corrupt the progress.
  @override
  PlayerProgress record(PlayerProgress progress, GameResult result) {
    if (result.gameId != progress.gameId) {
      throw ArgumentError.value(
        result.gameId,
        'result',
        'belongs to another variant than ${progress.gameId}',
      );
    }
    return switch (Score.higherOf(progress.bestScore, result.score)) {
      Present(value: final best) => progress.withBestScore(best),
      Empty() => progress,
    };
  }
}
