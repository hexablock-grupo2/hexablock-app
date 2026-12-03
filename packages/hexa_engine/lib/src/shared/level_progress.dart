import 'package:hexa_common/hexa_common.dart';

import 'score.dart';

/// What the player achieved in one level. Immutable.
final class LevelProgress {
  const LevelProgress({
    required this.completed,
    required this.best,
    required this.stars,
  });

  final bool completed;

  /// The best score, or empty when the variant gives no points.
  final Optional<Score> best;

  final int stars;

  /// The best of both: used when local and remote progress are synced.
  LevelProgress merge(LevelProgress other) => LevelProgress(
    completed: completed || other.completed,
    best: Score.higherOf(best, other.best),
    stars: other.stars > stars ? other.stars : stars,
  );

  @override
  bool operator ==(Object other) =>
      other is LevelProgress &&
      other.completed == completed &&
      other.best == best &&
      other.stars == stars;

  @override
  int get hashCode => Object.hash(completed, best, stars);
}
