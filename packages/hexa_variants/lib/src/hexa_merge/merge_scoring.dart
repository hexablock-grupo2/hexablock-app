import 'package:hexa_engine/hexa_engine.dart';

import 'merge_state.dart';
import 'tile_merged.dart';

/// How Hexa Merge scores a turn (§1.4): the sum of the values produced by
/// its merges. Two 8s that merge give 16 points.
final class MergeScoring implements IScoringPolicy<MergeState> {
  const MergeScoring();

  @override
  Score score(
    MergeState before,
    MergeState after,
    List<GameEvent> events,
    Duration elapsed,
  ) => Score(
    events.whereType<TileMerged>().fold(0, (sum, merge) => sum + merge.value),
  );
}
