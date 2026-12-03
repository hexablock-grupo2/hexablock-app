/// The limits of a Hexa Fit level's stars: finishing within [maxMoves]
/// moves gives one star, and within [maxTime] another (R5). They come from
/// each level's file.
final class StarThresholds {
  const StarThresholds({required this.maxMoves, required this.maxTime});

  final int maxMoves;
  final Duration maxTime;

  @override
  bool operator ==(Object other) =>
      other is StarThresholds &&
      other.maxMoves == maxMoves &&
      other.maxTime == maxTime;

  @override
  int get hashCode => Object.hash(maxMoves, maxTime);
}
