import 'package:hexa_common/hexa_common.dart';

import '../progress/progress_repository.dart';
import '../shared/app_error.dart';
import '../shared/query_service.dart';
import 'get_available_themes.dart';
import 'theme_unlock_evaluator.dart';
import 'theme_unlock_repository.dart';
import 'theme_unlock_rule.dart';

/// Evaluates which themes are unlocked from the player's progress and
/// previously persisted unlocks, saving any newly unlocked themes so they stay
/// available.
final class GetAvailableThemesUseCase
    implements IQueryService<GetAvailableThemes, List<ThemeAvailability>> {
  GetAvailableThemesUseCase({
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
  Future<Result<List<ThemeAvailability>, AppError>> execute(
    GetAvailableThemes query,
  ) async => switch (await evaluateThemeUnlocks(
    progress: progress,
    unlocks: unlocks,
    themes: _themes,
    rulesByTheme: _rulesByTheme,
  )) {
    Failure(:final error) => Failure(error),
    Success(value: final evaluation) => Success(evaluation.availability),
  };
}
