import 'package:hexa_engine/hexa_engine.dart';

/// The numbered tile of Hexa Merge: a power of two (2, 4, 8…).
///
/// The statement says the cell is an `int`, but in Dart `int` cannot
/// implement an interface, and the slider needs cells that are
/// `IMergeable`. So the number lives inside this class.
final class NumberTile implements IMergeable<NumberTile> {
  /// Throws [ArgumentError] when [value] is not a power of two from 2 up.
  NumberTile(this.value) {
    if (value < 2 || value & (value - 1) != 0) {
      throw ArgumentError.value(value, 'value', 'must be a power of two');
    }
  }

  final int value;

  /// Two tiles merge when they have the same number.
  @override
  bool canMergeWith(NumberTile other) => other.value == value;

  /// The merged tile has the sum: twice the number.
  @override
  NumberTile mergeWith(NumberTile other) => NumberTile(value + other.value);

  @override
  bool operator ==(Object other) => other is NumberTile && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'NumberTile($value)';
}
