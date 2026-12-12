import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// How a variant's progress unlocks a theme.
@immutable
sealed class ThemeUnlockRequirement {
  const ThemeUnlockRequirement();

  /// Unlocks once at least [count] levels of the variant are completed.
  const factory ThemeUnlockRequirement.levelsCompleted(int count) =
      LevelsCompletedRequirement;

  /// Unlocks once the player's best score reaches at least [score] points.
  const factory ThemeUnlockRequirement.bestScore(int score) =
      BestScoreRequirement;

  /// The target number to reach.
  int get target;

  /// Current progress toward [target] in [progress].
  int progressOf(PlayerProgress progress);

  /// Whether [progress] satisfies this requirement.
  bool isSatisfiedBy(PlayerProgress progress) => progressOf(progress) >= target;
}

/// Unlocks a theme by completing a number of levels.
@immutable
final class LevelsCompletedRequirement extends ThemeUnlockRequirement {
  const LevelsCompletedRequirement(this.count);

  final int count;

  @override
  int get target => count;

  @override
  int progressOf(PlayerProgress progress) =>
      progress.levels().values.where((level) => level.completed).length;

  @override
  bool operator ==(Object other) =>
      other is LevelsCompletedRequirement && other.count == count;

  @override
  int get hashCode => count.hashCode;
}

/// Unlocks a theme by reaching a high score in an endless variant.
@immutable
final class BestScoreRequirement extends ThemeUnlockRequirement {
  const BestScoreRequirement(this.score);

  final int score;

  @override
  int get target => score;

  @override
  int progressOf(PlayerProgress progress) => switch (progress.bestScore) {
    Present(value: final best) => best.points,
    Empty() => 0,
  };

  @override
  bool operator ==(Object other) =>
      other is BestScoreRequirement && other.score == score;

  @override
  int get hashCode => score.hashCode;
}

/// Associates a theme id with the variant progress that unlocks it.
@immutable
final class ThemeUnlockRule {
  const ThemeUnlockRule({
    required this.themeId,
    required this.gameId,
    required this.requirement,
  });

  final String themeId;
  final GameId gameId;
  final ThemeUnlockRequirement requirement;

  @override
  bool operator ==(Object other) =>
      other is ThemeUnlockRule &&
      other.themeId == themeId &&
      other.gameId == gameId &&
      other.requirement == requirement;

  @override
  int get hashCode => Object.hash(themeId, gameId, requirement);
}

/// Whether a theme is available to select and, if gated, the player's progress
/// toward unlocking it.
@immutable
final class ThemeAvailability {
  const ThemeAvailability({
    required this.themeId,
    required this.unlocked,
    this.rule = const Optional.empty(),
    this.currentProgress = 0,
    this.targetProgress = 0,
  });

  final String themeId;
  final bool unlocked;
  final Optional<ThemeUnlockRule> rule;
  final int currentProgress;
  final int targetProgress;

  @override
  bool operator ==(Object other) =>
      other is ThemeAvailability &&
      other.themeId == themeId &&
      other.unlocked == unlocked &&
      other.rule == rule &&
      other.currentProgress == currentProgress &&
      other.targetProgress == targetProgress;

  @override
  int get hashCode =>
      Object.hash(themeId, unlocked, rule, currentProgress, targetProgress);
}
