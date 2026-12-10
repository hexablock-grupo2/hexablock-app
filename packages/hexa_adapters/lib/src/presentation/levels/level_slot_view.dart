import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// One level as the level selection screen draws it.
@immutable
final class LevelSlotView {
  const LevelSlotView({
    required this.levelId,
    required this.order,
    required this.unlocked,
    required this.completed,
    required this.stars,
  });

  /// [slot] as the screen draws it.
  factory LevelSlotView.of(LevelSlot slot) => LevelSlotView(
    levelId: slot.levelId,
    order: slot.order,
    unlocked: slot.unlocked,
    completed: slot.completed,
    stars: slot.stars,
  );

  final LevelId levelId;

  /// Its place in play order, from 1.
  final int order;

  final bool unlocked;
  final bool completed;

  /// The most stars won in it, from 0.
  final int stars;

  @override
  bool operator ==(Object other) =>
      other is LevelSlotView &&
      other.levelId == levelId &&
      other.order == order &&
      other.unlocked == unlocked &&
      other.completed == completed &&
      other.stars == stars;

  @override
  int get hashCode => Object.hash(levelId, order, unlocked, completed, stars);
}
