import 'package:hexa_common/hexa_common.dart';

import 'game_id.dart';
import 'level_id.dart';
import 'level_progress.dart';
import 'score.dart';

/// Everything the player achieved in one variant: the best score and the
/// progress of each level. Immutable: every change returns a new object.
///
/// The best score is empty until a game with points is recorded, so a
/// variant that keeps its progress by level never shows a best score of 0.
final class PlayerProgress {
  /// No progress yet in [gameId].
  PlayerProgress.empty(GameId gameId)
    : this._(
        gameId,
        const Optional<Score>.empty(),
        const <LevelId, LevelProgress>{},
      );

  PlayerProgress._(
    this._gameId,
    this._bestScore,
    Map<LevelId, LevelProgress> levels,
  ) : _levels = Map.unmodifiable(levels);

  final GameId _gameId;
  final Optional<Score> _bestScore;
  final Map<LevelId, LevelProgress> _levels;

  GameId get gameId => _gameId;

  Optional<Score> get bestScore => _bestScore;

  /// The progress of [level], or empty when it has not been played.
  Optional<LevelProgress> levelProgress(LevelId level) {
    final progress = _levels[level];
    return progress == null ? const Optional.empty() : Optional.of(progress);
  }

  /// Every level with progress, without any order. It cannot be changed.
  ///
  /// It is for saving or sending the whole progress. The play order and
  /// which levels are open come from elsewhere.
  Map<LevelId, LevelProgress> levels() => _levels;

  /// This progress with [score] as the best score.
  PlayerProgress withBestScore(Score score) =>
      PlayerProgress._(_gameId, Optional.of(score), _levels);

  /// This progress with [progress] recorded for [level].
  PlayerProgress withLevel(LevelId level, LevelProgress progress) =>
      PlayerProgress._(_gameId, _bestScore, {..._levels, level: progress});

  /// The best of both: used when local and remote progress are synced.
  PlayerProgress merge(PlayerProgress other) {
    final levels = {..._levels};
    other._levels.forEach((level, progress) {
      final mine = levels[level];
      levels[level] = mine == null ? progress : mine.merge(progress);
    });
    return PlayerProgress._(
      _gameId,
      Score.higherOf(_bestScore, other._bestScore),
      levels,
    );
  }
}
