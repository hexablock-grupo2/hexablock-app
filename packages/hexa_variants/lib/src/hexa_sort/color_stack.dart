import 'package:hexa_common/hexa_common.dart';

import '../shared/tile_color.dart';

/// A stack of coloured chips, bottom first: the content of a Hexa Sort cell
/// and the piece the tray offers. Immutable: giving or receiving chips
/// returns a new stack.
final class ColorStack {
  /// Throws [ArgumentError] when [chips] is empty: a stack has at least one
  /// chip; an empty cell holds no stack at all.
  ColorStack(Iterable<TileColor> chips) : _chips = List.unmodifiable(chips) {
    if (_chips.isEmpty) {
      throw ArgumentError.value(chips, 'chips', 'must not be empty');
    }
  }

  /// [count] chips of one [color].
  ColorStack.of(TileColor color, int count)
    : this([for (var i = 0; i < count; i++) color]);

  final List<TileColor> _chips;

  /// The colour on top of the stack.
  TileColor topColor() => _chips.last;

  /// How many chips of the top colour are together on top.
  int topRun() {
    final top = topColor();
    var run = 0;
    for (var i = _chips.length - 1; i >= 0 && _chips[i] == top; i--) {
      run++;
    }
    return run;
  }

  /// This stack with [count] more chips of [color] on top.
  ColorStack withOnTop(TileColor color, int count) =>
      ColorStack([..._chips, for (var i = 0; i < count; i++) color]);

  /// This stack without its top [count] chips, or empty when nothing is
  /// left (the cell becomes free).
  Optional<ColorStack> withoutTop(int count) => count >= _chips.length
      ? const Optional.empty()
      : Optional.of(ColorStack(_chips.sublist(0, _chips.length - count)));

  @override
  bool operator ==(Object other) {
    if (other is! ColorStack || other._chips.length != _chips.length) {
      return false;
    }
    for (var i = 0; i < _chips.length; i++) {
      if (other._chips[i] != _chips[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_chips);

  @override
  String toString() => 'ColorStack(${_chips.map((c) => c.name).join(', ')})';
}
