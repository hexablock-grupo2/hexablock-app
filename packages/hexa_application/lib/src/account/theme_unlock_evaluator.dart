import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../progress/progress_repository.dart';
import '../shared/app_error.dart';
import 'theme_unlock_repository.dart';
import 'theme_unlock_rule.dart';

/// Result of evaluating theme availability and newly unlocked theme ids.
final class ThemeUnlockEvaluation {
  const ThemeUnlockEvaluation({
    required this.availability,
    required this.newlyUnlocked,
  });

  final List<ThemeAvailability> availability;
  final List<String> newlyUnlocked;
}

/// Evaluates all theme unlock rules against persisted progress (optionally
/// folded with an in-memory [liveScore] for [gameId]) and persists newly earned
/// theme ids.
Future<Result<ThemeUnlockEvaluation, AppError>> evaluateThemeUnlocks({
  required IProgressRepository progress,
  required IThemeUnlockRepository unlocks,
  required List<String> themes,
  required Map<String, ThemeUnlockRule> rulesByTheme,
  Optional<GameId> gameId = const Optional.empty(),
  Optional<int> liveScore = const Optional.empty(),
}) async {
  final Set<String> stored;
  switch (await unlocks.loadUnlocked()) {
    case Failure(:final error):
      return Failure(error);
    case Success(value: final ids):
      stored = ids;
  }
  final Map<GameId, PlayerProgress> allProgress;
  switch (await progress.loadAll()) {
    case Failure(:final error):
      return Failure(error);
    case Success(value: final list):
      allProgress = {for (final item in list) item.gameId: item};
  }

  if ((gameId, liveScore)
      case (Present(value: final id), Present(value: final points))
      when points >= 0) {
    final current = allProgress[id] ?? PlayerProgress.empty(id);
    final live = Score(points);
    final isHigher = switch (current.bestScore) {
      Present(value: final best) => live.isHigherThan(best),
      Empty() => true,
    };
    if (isHigher) {
      allProgress[id] = current.withBestScore(live);
    }
  }

  final updated = {...stored};
  final availability = <ThemeAvailability>[];
  final newlyUnlocked = <String>[];

  for (final themeId in themes) {
    final rule = rulesByTheme[themeId];
    if (rule == null) {
      availability.add(ThemeAvailability(themeId: themeId, unlocked: true));
      continue;
    }
    final gameProgress =
        allProgress[rule.gameId] ?? PlayerProgress.empty(rule.gameId);
    final current = rule.requirement.progressOf(gameProgress);
    final target = rule.requirement.target;
    final earnedNow = rule.requirement.isSatisfiedBy(gameProgress);
    final unlocked = stored.contains(themeId) || earnedNow;
    if (earnedNow) {
      if (!stored.contains(themeId)) {
        newlyUnlocked.add(themeId);
      }
      updated.add(themeId);
    }
    availability.add(
      ThemeAvailability(
        themeId: themeId,
        unlocked: unlocked,
        rule: Optional.of(rule),
        currentProgress: current,
        targetProgress: target,
      ),
    );
  }

  if (updated.length != stored.length || !stored.containsAll(updated)) {
    if (await unlocks.saveUnlocked(updated) case Failure(:final error)) {
      return Failure(error);
    }
  }

  return Success(
    ThemeUnlockEvaluation(
      availability: List.unmodifiable(availability),
      newlyUnlocked: List.unmodifiable(newlyUnlocked),
    ),
  );
}
