import '../board_view.dart';

/// What the home screen shows for one game variant.
final class VariantCardView {
  const VariantCardView({
    required this.id,
    required this.title,
    required this.preview,
    this.hasLevels = false,
  });

  /// Stable variant id (for example `hexa-lines`), also used to look up the
  /// variant's translated hint in layer 4.
  final String id;

  /// Proper name shown on the play button (for example `HEXA LINES`).
  final String title;

  /// Small board drawn on the card.
  final BoardView preview;

  /// Level-based variant (Hexa Fit, Hexa Sort): it opens the level selection
  /// and its leaderboard can be filtered by level.
  final bool hasLevels;
}
