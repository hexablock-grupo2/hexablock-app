import 'package:hexa_engine/hexa_engine.dart';

import 'fit_state.dart';
import 'star_thresholds.dart';

/// The stars of a finished Hexa Fit level (R5): one for finishing, one more
/// for finishing within the level's moves, and one more for finishing within
/// its time.
///
/// The moves are the session's: placing, removing, undoing and redoing all
/// count (team decision); turning a piece is not a move. Paused time does
/// not count.
final class FitStarRating implements IStarRating<FitState> {
  const FitStarRating(this._thresholds);

  final StarThresholds _thresholds;

  @override
  int rate(FitState finalState, PlayStats stats) =>
      1 +
      (stats.moves <= _thresholds.maxMoves ? 1 : 0) +
      (stats.elapsed <= _thresholds.maxTime ? 1 : 0);
}
