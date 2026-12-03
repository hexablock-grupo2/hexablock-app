import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/tile_color.dart';
import 'color_stack.dart';

/// The stacks the Hexa Sort tray offers, forever: 2 to 4 chips, one colour
/// on top and, under it, sometimes a second colour. Colours come from the
/// level.
final class SortStackSource implements IPieceSource<ColorStack> {
  /// Throws [ArgumentError] when [colors] is empty.
  SortStackSource(List<TileColor> colors, this._random)
    : _colors = List.unmodifiable(colors) {
    if (_colors.isEmpty) {
      throw ArgumentError.value(colors, 'colors', 'must not be empty');
    }
  }

  static const int _minChips = 2;
  static const int _maxChips = 4;

  final List<TileColor> _colors;
  final IRandomSource _random;

  /// It never runs out.
  @override
  bool isExhausted() => false;

  @override
  @useResult
  Optional<ColorStack> next() {
    final count = _minChips + _random.nextInt(_maxChips - _minChips + 1);
    final top = _colors[_random.nextInt(_colors.length)];
    final bottom = _colors[_random.nextInt(_colors.length)];
    // At least one chip of the top colour.
    final bottomCount = _random.nextInt(count);
    return Optional.of(
      ColorStack([
        for (var i = 0; i < bottomCount; i++) bottom,
        for (var i = bottomCount; i < count; i++) top,
      ]),
    );
  }
}
