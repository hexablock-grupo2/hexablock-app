import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/game_outcome.dart';
import '../turn/rejection_reason.dart';

/// The phase a game session is in: playing, paused or finished (State).
///
/// The session asks its phase instead of checking `if (paused)`. Phases are
/// immutable: every change of phase returns the next one.
abstract interface class ISessionPhase {
  /// Whether a move may be played now, or why not.
  Result<void, RejectionReason> checkMoveAllowed();

  /// The phase after a turn with [outcome], played at [at].
  @useResult
  ISessionPhase afterTurn(GameOutcome outcome, DateTime at);

  /// The phase after pausing at [at]. A finished game cannot be paused.
  /// Pausing a paused game changes nothing.
  @useResult
  Result<ISessionPhase, RejectionReason> pause(DateTime at);

  /// The phase after resuming at [at]. A finished game cannot be resumed.
  /// Resuming a game in play changes nothing.
  @useResult
  Result<ISessionPhase, RejectionReason> resume(DateTime at);

  bool isPaused();

  /// The time played until [at]. Paused time does not count.
  Duration playedTime(DateTime at);
}
