import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/idle_hint_mapper.dart';
import '../../presentation/views/allowed_gestures.dart';
import '../../presentation/views/board_gesture.dart';
import '../../presentation/views/idle_hint.dart';

/// Hints a Hexa Lines move: the piece and the spot, among those the game
/// allows, that complete the most lines, and then the nearest to the centre.
/// Which moves are legal comes from the game, but counting the lines that a
/// placement completes is worked out here, from the board.
final class LinesIdleHint implements IIdleHintMapper<LinesState> {
  const LinesIdleHint();

  @override
  IdleHint toHint(LinesState state, AllowedGestures allowed) {
    final board = state.board();
    final lines = _linesOf(board);
    _Spot? best;
    for (final gesture in allowed.allowed) {
      if (gesture is! PlaceTrayItem ||
          gesture.trayIndex < 0 ||
          gesture.trayIndex >= state.tray.length) {
        continue;
      }
      final cells = state.tray[gesture.trayIndex].shape.placedAt(
        HexCoord(gesture.q, gesture.r),
      );
      final spot = _Spot(
        gesture.trayIndex,
        cells,
        _completed(board, lines, cells),
      );
      if (best == null || spot.isBetterThan(best)) {
        best = spot;
      }
    }
    if (best == null) {
      return IdleHint.none;
    }
    return IdleHint(
      wiggle: Optional.of(best.trayIndex),
      glow: [for (final cell in best.cells) (cell.q, cell.r)],
    );
  }

  static List<HexLine> _linesOf(HexBoard<TileColor> board) {
    final lines = <HexLine>[];
    for (final axis in HexAxis.values) {
      final found = board.linesAlong(axis);
      for (
        var next = found.next();
        next is Present<HexLine>;
        next = found.next()
      ) {
        lines.add(next.value);
      }
    }
    return lines;
  }

  /// How many lines would be full once [cells] are filled.
  static int _completed(
    HexBoard<TileColor> board,
    List<HexLine> lines,
    List<HexCoord> cells,
  ) {
    final placed = cells.toSet();
    return lines
        .where(
          (line) =>
              line.cells.any(placed.contains) &&
              line.cells.every(
                (cell) => placed.contains(cell) || !board.isEmptyAt(cell),
              ),
        )
        .length;
  }
}

/// A piece of the tray at a place, and how good that is.
final class _Spot {
  _Spot(this.trayIndex, this.cells, this.lines)
    : distance =
          cells.fold(0, (sum, c) => sum + c.q * c.q + c.r * c.r + c.q * c.r) /
          cells.length;

  final int trayIndex;
  final List<HexCoord> cells;

  /// Lines it completes.
  final int lines;

  /// How far its cells are from the centre, on average.
  final double distance;

  /// More lines win; with the same number, the nearer to the centre. Equal
  /// spots keep the first one found.
  bool isBetterThan(_Spot other) =>
      lines > other.lines ||
      (lines == other.lines && distance < other.distance);
}
