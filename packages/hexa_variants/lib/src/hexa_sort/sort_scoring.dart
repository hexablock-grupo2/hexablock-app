import 'package:hexa_engine/hexa_engine.dart';

import 'sort_state.dart';
import 'stack_completed.dart';
import 'stack_merged.dart';

/// How Hexa Sort scores a turn: 1 point for every chip that moves in the
/// cascade, plus 50 for every completed stack. Both numbers can be changed
/// when the policy is built.
///
/// Example: a placed stack sets off two transfers of 3 and 4 chips, and the
/// second one completes a stack: 3 + 4 + 50 = 57 points.
final class SortScoring implements IScoringPolicy<SortState> {
  const SortScoring({this._pointsPerChip = 1, this._pointsPerStack = 50});

  final int _pointsPerChip;
  final int _pointsPerStack;

  @override
  Score score(
    SortState before,
    SortState after,
    List<GameEvent> events,
    Duration elapsed,
  ) {
    final chips = events.whereType<StackMerged>().fold(
      0,
      (sum, event) => sum + event.count,
    );
    final stacks = events.whereType<StackCompleted>().length;
    return Score(chips * _pointsPerChip + stacks * _pointsPerStack);
  }
}
