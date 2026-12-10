import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import 'value_equality.dart';

/// One cell of a board as the screen draws it. An empty cell has only its
/// coordinates.
///
/// [layers] is not copied, so whoever builds the cell must not change the
/// list afterwards.
@immutable
final class CellView {
  const CellView({
    required this.q,
    required this.r,
    this.color = const Optional.empty(),
    this.label = const Optional.empty(),
    this.layers = const [],
  });

  /// Axial coordinates of the cell.
  final int q;
  final int r;

  /// Palette token, such as `red`, `tile-64` or `piece-3`. The screen turns
  /// it into a colour.
  final Optional<String> color;

  /// Text drawn on the cell, such as the number of a tile.
  final Optional<String> label;

  /// Palette tokens of stacked chips, from the bottom to the top.
  final List<String> layers;

  @override
  bool operator ==(Object other) =>
      other is CellView &&
      other.q == q &&
      other.r == r &&
      other.color == color &&
      other.label == label &&
      sameElements(other.layers, layers);

  @override
  int get hashCode => Object.hash(q, r, color, label, Object.hashAll(layers));
}
