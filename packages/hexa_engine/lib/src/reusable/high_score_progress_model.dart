import 'package:hexa_common/hexa_common.dart';

import '../capabilities/progress_model.dart';
import '../session/game_result.dart';
import '../shared/player_progress.dart';

/// Progress of the endless variants (Hexa Lines, Hexa Merge): only the best
/// score counts. A game ends in defeat, and its score still counts.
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
    return switch (progress.bestScore) {
      Present(value: final best) when !result.score.isHigherThan(best) =>
        progress,
      _ => progress.withBestScore(result.score),
    };
  }
}
