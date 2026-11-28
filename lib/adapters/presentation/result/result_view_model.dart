import 'game_result_view.dart';

/// Main button of the result screen (statement §5.1.7).
enum ResultAction { nextLevel, newGame, retry }

/// What the result screen shows.
final class ResultSummary {
  const ResultSummary({
    required this.victory,
    required this.score,
    required this.primaryAction,
    this.stars,
  });

  final bool victory;
  final int score;
  final int? stars;
  final ResultAction primaryAction;
}

/// Decides what the result screen offers. The result never changes while
/// the screen is open, so this view model has nothing to notify.
class ResultViewModel {
  const ResultViewModel(this.result);

  final GameResultView result;

  ResultSummary get summary => ResultSummary(
    victory: result.victory,
    score: result.score,
    stars: result.stars,
    primaryAction: switch (result) {
      GameResultView(victory: false) => ResultAction.retry,
      GameResultView(nextLevelId: String()) => ResultAction.nextLevel,
      _ => ResultAction.newGame,
    },
  );
}
