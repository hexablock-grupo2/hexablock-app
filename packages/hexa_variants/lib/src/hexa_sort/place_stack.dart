import 'package:hexa_engine/hexa_engine.dart';

/// The only move of Hexa Sort: put the offered stack on the empty cell [at].
final class PlaceStack {
  const PlaceStack(this.at);

  final HexCoord at;

  @override
  bool operator ==(Object other) => other is PlaceStack && other.at == at;

  @override
  int get hashCode => at.hashCode;

  @override
  String toString() => 'PlaceStack($at)';
}
