import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:material_ui/material_ui.dart';

import '../../rendering/hex_layout.dart';

/// Where a carried tray item would land on the board, and what the game would
/// say to it there.
@immutable
class Landing {
  const Landing._(this.gesture, this.cells, this.answer);

  /// The landing of the tray item [index], of this [shape], when the middle
  /// of its anchor is at [point] of a [board] drawn with [layout]: the nearest
  /// cell where it fits, or else the cell under the anchor.
  factory Landing.at(
    Offset point, {
    required int index,
    required BoardView shape,
    required BoardView board,
    required HexLayout layout,
    required AllowedGestures allowed,
  }) {
    final (q, r) = layout.hexAt(point);
    var landing = Landing._on(q, r, index, shape, board, allowed);
    var nearest = _reach * layout.size;
    for (final (dq, dr) in _around) {
      final near = Landing._on(q + dq, r + dr, index, shape, board, allowed);
      final distance = (layout.centerOf(q + dq, r + dr) - point).distance;
      if (near.answer == GestureAnswer.allowed && distance <= nearest) {
        landing = near;
        nearest = distance;
      }
    }
    return landing;
  }

  factory Landing._on(
    int q,
    int r,
    int index,
    BoardView shape,
    BoardView board,
    AllowedGestures allowed,
  ) {
    final gesture = PlaceTrayItem(index, q, r);
    final cells = [for (final cell in shape.cells) (cell.q + q, cell.r + r)];
    final onBoard = board.cells.any((cell) => cells.contains((cell.q, cell.r)));
    return onBoard
        ? Landing._(gesture, cells, allowed.answerTo(gesture))
        : Landing._(gesture, const [], GestureAnswer.refused);
  }

  /// How far from its cell a piece may be let go, in hexagon sizes.
  static const double _reach = 1.05;

  /// A cell and the six around it.
  static const List<(int, int)> _around = [
    (0, 0),
    (1, 0),
    (0, 1),
    (-1, 1),
    (-1, 0),
    (0, -1),
    (1, -1),
  ];

  /// The gesture of letting the item go there.
  final PlaceTrayItem gesture;

  /// The cells it would cover. Empty when none is on the board: then there is
  /// nothing to outline, and it cannot land.
  final List<(int, int)> cells;

  final GestureAnswer answer;

  bool get fits => answer == GestureAnswer.allowed;

  /// Whether it can be outlined: it is over the board and its answer is known.
  bool get isShown => cells.isNotEmpty && answer != GestureAnswer.unknown;

  @override
  bool operator ==(Object other) =>
      other is Landing &&
      other.gesture == gesture &&
      other.answer == answer &&
      other.cells.length == cells.length;

  @override
  int get hashCode => Object.hash(gesture, answer, cells.length);
}
