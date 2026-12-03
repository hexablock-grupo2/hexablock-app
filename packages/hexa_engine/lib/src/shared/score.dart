import 'package:hexa_common/hexa_common.dart';

/// A number of points. Immutable: adding returns a new score.
///
/// A variant without points has no score at all (`Optional.empty()`), never
/// a score of zero: "no points" and "zero points" are not the same.
final class Score {
  const Score(this.points);

  /// No points.
  static const Score zero = Score(0);

  final int points;

  /// This score plus [other].
  Score plus(Score other) => Score(points + other.points);

  /// Whether this score beats [other].
  bool isHigherThan(Score other) => points > other.points;

  /// The higher of [a] and [b]. A missing score never beats a present one,
  /// so the answer is empty only when both are.
  static Optional<Score> higherOf(Optional<Score> a, Optional<Score> b) =>
      switch ((a, b)) {
        (Present(value: final first), Present(value: final second)) =>
          Optional.of(second.isHigherThan(first) ? second : first),
        (Present(), Empty()) => a,
        _ => b,
      };

  @override
  bool operator ==(Object other) => other is Score && other.points == points;

  @override
  int get hashCode => points.hashCode;

  @override
  String toString() => 'Score($points)';
}
