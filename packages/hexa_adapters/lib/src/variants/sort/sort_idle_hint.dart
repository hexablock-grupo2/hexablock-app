import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/idle_hint_mapper.dart';
import '../../presentation/views/allowed_gestures.dart';
import '../../presentation/views/board_gesture.dart';
import '../../presentation/views/idle_hint.dart';

/// Hints the next stack and, among the cells the game allows, the one with
/// the most neighbours whose top colour is the colour of that stack. With no
/// such cell, only the stack shakes.
final class SortIdleHint implements IIdleHintMapper<SortState> {
  const SortIdleHint();

  /// The tray holds one stack, at this place.
  static const int _stack = 0;

  @override
  IdleHint toHint(SortState state, AllowedGestures allowed) {
    final board = state.board();
    final color = state.next.topColor();
    HexCoord? best;
    var bestCount = 0;
    var anyAllowed = false;
    final cells = board.cells();
    for (
      var next = cells.next();
      next is Present<HexCoord>;
      next = cells.next()
    ) {
      final cell = next.value;
      if (allowed.answerTo(PlaceTrayItem(_stack, cell.q, cell.r)) !=
          GestureAnswer.allowed) {
        continue;
      }
      anyAllowed = true;
      final count = _neighborsOfColor(board, cell, color);
      if (count > bestCount) {
        best = cell;
        bestCount = count;
      }
    }
    if (!anyAllowed) {
      return IdleHint.none;
    }
    return IdleHint(
      wiggle: const Optional.of(_stack),
      glow: [if (best != null) (best.q, best.r)],
    );
  }

  static int _neighborsOfColor(
    HexBoard<ColorStack> board,
    HexCoord cell,
    TileColor color,
  ) {
    var count = 0;
    final neighbors = board.neighborsOf(cell);
    for (
      var next = neighbors.next();
      next is Present<HexCoord>;
      next = neighbors.next()
    ) {
      if (board.cellAt(next.value) case Present(value: final stack)) {
        if (stack.topColor() == color) {
          count++;
        }
      }
    }
    return count;
  }
}
