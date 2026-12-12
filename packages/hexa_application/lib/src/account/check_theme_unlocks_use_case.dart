import 'package:hexa_common/hexa_common.dart';

import '../progress/progress_repository.dart';
import '../shared/app_error.dart';
import '../shared/command_service.dart';
import 'check_theme_unlocks.dart';
import 'theme_unlock_evaluator.dart';
import 'theme_unlock_repository.dart';
import 'theme_unlock_rule.dart';

/// Evaluates whether progress or an updated score unlocked new themes, persists
/// the unlock state, and returns only the newly unlocked theme ids.
final class CheckThemeUnlocksUseCase
    implements ICommandService<CheckThemeUnlocks, List<String>> {
  CheckThemeUnlocksUseCase({
    required this.progress,
    required this.unlocks,
    required List<String> themes,
    required List<ThemeUnlockRule> rules,
  }) : _themes = List.unmodifiable(themes),
       _rulesByTheme = {for (final rule in rules) rule.themeId: rule};

  final IProgressRepository progress;
  final IThemeUnlockRepository unlocks;
  final List<String> _themes;
  final Map<String, ThemeUnlockRule> _rulesByTheme;

  @override
  Future<Result<List<String>, AppError>> execute(
    CheckThemeUnlocks command,
  ) async => switch (await evaluateThemeUnlocks(
    progress: progress,
    unlocks: unlocks,
    themes: _themes,
    rulesByTheme: _rulesByTheme,
    gameId: command.gameId,
    liveScore: command.score,
  )) {
    Failure(:final error) => Failure(error),
    Success(value: final evaluation) => Success(evaluation.newlyUnlocked),
  };
}
