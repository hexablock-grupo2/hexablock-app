import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// What a variant's leaderboard ranks by.
enum LeaderboardUnit { points, stars }

/// What the screens need to know about a variant, as data, so they never ask
/// which variant it is.
@immutable
final class VariantDescriptor {
  const VariantDescriptor({
    required this.gameId,
    required this.hasLevels,
    required this.hasUndo,
    required this.hasRedo,
    required this.timed,
    required this.leaderboardUnit,
    required this.maxStars,
  });

  final GameId gameId;

  /// Whether the player picks a level before playing.
  final bool hasLevels;

  /// Whether the game screen shows the undo and redo buttons.
  final bool hasUndo;
  final bool hasRedo;

  /// Whether the game screen shows a stopwatch.
  final bool timed;

  final LeaderboardUnit leaderboardUnit;

  /// The most stars a level can give, or empty when the variant gives none.
  final Optional<int> maxStars;
}
