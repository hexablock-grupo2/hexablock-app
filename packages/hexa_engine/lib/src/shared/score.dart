/// A number of points. Immutable: adding returns a new score.
final class Score {
  const Score(this.points);

  /// No points.
  static const Score zero = Score(0);

  final int points;

  /// This score plus [other].
  Score plus(Score other) => Score(points + other.points);

  /// Whether this score beats [other].
  bool isHigherThan(Score other) => points > other.points;

  @override
  bool operator ==(Object other) => other is Score && other.points == points;

  @override
  int get hashCode => points.hashCode;

  @override
  String toString() => 'Score($points)';
}
