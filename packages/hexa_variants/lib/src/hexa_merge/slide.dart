import 'package:hexa_engine/hexa_engine.dart';

/// The only move of Hexa Merge: slide every tile in one of the six
/// directions.
final class Slide {
  const Slide(this.direction);

  final HexDirection direction;

  @override
  bool operator ==(Object other) =>
      other is Slide && other.direction == direction;

  @override
  int get hashCode => direction.hashCode;

  @override
  String toString() => 'Slide(${direction.name})';
}
