import 'dart:math' as math;

import 'package:hexa_engine/hexa_engine.dart';

import 'line_cleared.dart';
import 'lines_state.dart';
import 'piece_placed.dart';

/// How Hexa Lines scores a turn (§1.1, team formula R6):
///
///     placed cells + cleared cells × 10 × multiplier
///
/// The multiplier is the number of lines cleared in the turn (combo), plus
/// the streak bonus: one for each previous turn in a row that also cleared a
/// line, capped at 4. The cap applies to the streak bonus only, so the
/// multiplier itself has no cap and can go above 4 (one line with the bonus
/// at its cap gives 5). Both numbers can be changed when the policy is built.
///
/// Example: a 3-cell piece completes 2 lines (17 cells), and the turn
/// before also cleared one: 3 + 17 × 10 × (2 + 1) = 513 points.
final class LinesScoring implements IScoringPolicy<LinesState> {
  const LinesScoring({this._clearedCellBonus = 10, this._maxStreakBonus = 4});

  final int _clearedCellBonus;
  final int _maxStreakBonus;

  @override
  Score score(
    LinesState before,
    LinesState after,
    List<GameEvent> events,
    PlayStats stats,
  ) {
    final placed = events.whereType<PiecePlaced>().fold(
      0,
      (sum, event) => sum + event.cells,
    );
    final clearing = events.whereType<LineCleared>();
    if (clearing.isEmpty) {
      return Score(placed);
    }
    final cleared = clearing.first;
    final streakBonus = math.min(after.streak - 1, _maxStreakBonus);
    final multiplier = cleared.lines.length + streakBonus;
    return Score(
      placed + cleared.clearedCells * _clearedCellBonus * multiplier,
    );
  }
}
