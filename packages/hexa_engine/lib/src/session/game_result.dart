import 'package:hexa_common/hexa_common.dart';

import '../shared/game_id.dart';
import '../shared/game_outcome.dart';
import '../shared/level_id.dart';
import '../shared/score.dart';

/// How a finished game ended: what the progress model records.
final class GameResult {
  const GameResult({
    required this.gameId,
    required this.levelId,
    required this.outcome,
    required this.score,
    required this.stars,
  });

  final GameId gameId;

  /// Empty for the endless variants.
  final Optional<LevelId> levelId;
  final GameOutcome outcome;

  /// Empty when the variant gives no points.
  final Optional<Score> score;

  /// Empty when the variant does not award stars.
  final Optional<int> stars;
}
