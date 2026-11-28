import '../common/app_error.dart';
import '../common/result.dart';
import 'game_result_view.dart';

/// What the result screen shows (v0 `ResultView`).
final class ResultView {
  const ResultView({
    required this.victory,
    required this.score,
    required this.hasNextLevel,
    this.stars,
  });

  final bool victory;
  final int score;

  /// Null when the variant has no star rating.
  final int? stars;
  final bool hasNextLevel;
}

/// The three ways to go on from the result screen (statement §5.1.7).
enum ResultAction { nextLevel, newGame, retry }

/// Error codes of [ResultViewModel] failures.
abstract final class ResultErrorCodes {
  static const String noNextLevel = 'no-next-level';
}

/// Result screen view model with the v0 `ResultViewModel` signatures. In
/// the v0 the three actions start the next game through the StartGame use
/// case; until the application layer exists they only check that the
/// action is possible, and the navigator opens the game.
class ResultViewModel {
  const ResultViewModel(this.result);

  final GameResultView result;

  ResultView summary() => ResultView(
    victory: result.victory,
    score: result.score,
    stars: result.stars,
    hasNextLevel: result.victory && result.nextLevelId != null,
  );

  /// Possible only after winning a level that has a next one.
  Future<Result<void, AppError>> nextLevel() async => summary().hasNextLevel
      ? const Success(null)
      : const Failure(
          AppError(ResultErrorCodes.noNextLevel, 'There is no next level'),
        );

  /// Plays the same game or level again.
  Future<Result<void, AppError>> retry() async => const Success(null);

  /// Starts a new game of the same variant.
  Future<Result<void, AppError>> newGame() async => const Success(null);
}
