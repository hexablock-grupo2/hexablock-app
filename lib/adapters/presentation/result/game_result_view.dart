/// How a game ended, as the result screen needs it (v0 `GameResult` mapped
/// to primitives).
final class GameResultView {
  const GameResultView({
    required this.variantId,
    required this.victory,
    required this.score,
    this.levelId,
    this.stars,
    this.nextLevelId,
  });

  final String variantId;

  /// Null for endless variants (Hexa Lines, Hexa Merge).
  final String? levelId;
  final bool victory;
  final int score;

  /// Null when the variant has no star rating.
  final int? stars;

  /// Next level to unlock, or null when there is none.
  final String? nextLevelId;
}
