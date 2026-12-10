import 'package:hexa_engine/hexa_engine.dart';

/// The second fake cell: a drop of water. Two drops of the same size merge
/// into one drop as big as both.
final class Drop implements IMergeable<Drop> {
  const Drop(this.size);

  final int size;

  @override
  bool canMergeWith(Drop other) => size == other.size;

  @override
  Drop mergeWith(Drop other) => Drop(size + other.size);

  @override
  bool operator ==(Object other) => other is Drop && other.size == size;

  @override
  int get hashCode => size.hashCode;

  @override
  String toString() => 'Drop($size)';
}
