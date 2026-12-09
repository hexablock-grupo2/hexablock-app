import '../contracts/star_rating.dart';
import '../shared/score.dart';

/// One star for each limit the score reaches: with limits of 1000, 1500 and
/// 2000 points, a game of 1700 points is worth two stars.
///
/// It only looks at the points, so any variant can award stars with it.
final class ScoreStarRating implements IStarRating {
  /// [_limits] has the points each star needs, one per star.
  const ScoreStarRating(this._limits);

  final List<Score> _limits;

  @override
  int rate(Score score) =>
      _limits.where((limit) => !limit.isHigherThan(score)).length;
}
