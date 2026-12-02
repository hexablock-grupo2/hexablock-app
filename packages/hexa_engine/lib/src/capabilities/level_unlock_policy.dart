import '../shared/level_id.dart';
import '../shared/player_progress.dart';

/// Which levels the player may open. Only variants with levels implement it,
/// so the endless variants do not carry a method they never need (ISP).
abstract interface class ILevelUnlockPolicy {
  /// Whether [level] is open, given [progress] and the levels in their
  /// playing order ([ordered]).
  bool isUnlocked(
    PlayerProgress progress,
    LevelId level,
    List<LevelId> ordered,
  );
}
