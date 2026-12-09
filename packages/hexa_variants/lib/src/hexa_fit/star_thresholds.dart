/// The two goals of a Hexa Fit level: finishing within [maxMoves] moves and
/// within [maxTime]. Each one gives points, and with them a star (R5). They
/// come from each level's file.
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
