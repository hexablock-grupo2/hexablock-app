import 'package:hexa_common/hexa_common.dart';

import '../capabilities/level_unlock_policy.dart';
import '../capabilities/progress_model.dart';
import '../session/game_result.dart';
import '../shared/game_outcome.dart';
import '../shared/level_id.dart';
import '../shared/level_progress.dart';
import '../shared/player_progress.dart';

/// Progress of the variants with levels (Hexa Fit with stars, Hexa Sort
/// without): which levels are completed, the best score of each (for
/// variants with points) and, for levels with stars, the most stars of each.
///
/// It also decides which levels are open (ISP: the endless variants do not
/// implement [ILevelUnlockPolicy]).
final class LevelsProgressModel implements IProgressModel, ILevelUnlockPolicy {
  /// For levels that award stars (Hexa Fit).
  const LevelsProgressModel.withStars() : _withStars = true;

  /// For levels without stars (Hexa Sort).
  const LevelsProgressModel.withoutStars() : _withStars = false;

  final bool _withStars;

  /// Only a victory completes a level; a defeat changes nothing. Each value
  /// keeps the best of the old and the new one, so a worse replay never
  /// loses stars or points.
  ///
  /// Throws [ArgumentError] when [result] belongs to another variant than
  /// [progress], or has no level: both are programming errors.
  @override
  PlayerProgress record(PlayerProgress progress, GameResult result) {
    if (result.gameId != progress.gameId) {
      throw ArgumentError.value(
        result.gameId,
        'result',
        'belongs to another variant than ${progress.gameId}',
      );
    }
    final level = switch (result.levelId) {
      Present(:final value) => value,
      Empty() => throw ArgumentError.value(
        result,
        'result',
        'has no level, so it is not from a variant with levels',
      ),
    };
    if (result.outcome != GameOutcome.victory) {
      return progress;
    }
    final achieved = LevelProgress(
      completed: true,
      best: result.score,
      stars: _starsOf(result),
    );
    return progress.withLevel(level, switch (progress.levelProgress(level)) {
      Present(value: final before) => before.merge(achieved),
      Empty() => achieved,
    });
  }

  /// The first level is always open; any other level opens when the one
  /// before it is completed. A completed level stays open even if the order
  /// changes (for example, after new levels are downloaded). A level that is
  /// not in [ordered] is closed.
  @override
  bool isUnlocked(
    PlayerProgress progress,
    LevelId level,
    List<LevelId> ordered,
  ) {
    final index = ordered.indexOf(level);
    if (index < 0) {
      return false;
    }
    return index == 0 ||
        _isCompleted(progress, level) ||
        _isCompleted(progress, ordered[index - 1]);
  }

  int _starsOf(GameResult result) => switch (result.stars) {
    Present(:final value) when _withStars => value,
    _ => 0,
  };

  static bool _isCompleted(PlayerProgress progress, LevelId level) =>
      switch (progress.levelProgress(level)) {
        Present(:final value) => value.completed,
        Empty() => false,
      };
}
