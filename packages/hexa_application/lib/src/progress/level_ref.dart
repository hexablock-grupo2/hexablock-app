import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// A level in a game's list: what it is called and where it goes.
@immutable
final class LevelRef {
  const LevelRef({required this.levelId, required this.order});

  /// The level.
  final LevelId levelId;

  /// Its place in play order, from 1.
  final int order;

  @override
  bool operator ==(Object other) =>
      other is LevelRef && other.levelId == levelId && other.order == order;

  @override
  int get hashCode => Object.hash(levelId, order);

  @override
  String toString() => 'LevelRef(${levelId.value}, $order)';
}
