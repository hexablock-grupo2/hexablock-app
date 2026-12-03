import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// One level as the level selection screen shows it.
@immutable
final class LevelSlot {
  const LevelSlot({
    required this.levelId,
    required this.order,
    required this.unlocked,
    required this.completed,
    required this.stars,
  });

  /// The level.
  final LevelId levelId;

  /// Its place in play order, from 1.
  final int order;

  /// Whether the player can play it.
  final bool unlocked;

  /// Whether the player has won it.
  final bool completed;

  /// The most stars won in it, from 0.
  final int stars;

  @override
  bool operator ==(Object other) =>
      other is LevelSlot &&
      other.levelId == levelId &&
      other.order == order &&
      other.unlocked == unlocked &&
      other.completed == completed &&
      other.stars == stars;

  @override
  int get hashCode => Object.hash(levelId, order, unlocked, completed, stars);

  @override
  String toString() =>
      'LevelSlot(${levelId.value}, $order, unlocked: $unlocked, '
      'completed: $completed, stars: $stars)';
}
