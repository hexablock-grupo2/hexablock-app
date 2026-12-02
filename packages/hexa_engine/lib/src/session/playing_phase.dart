import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/game_outcome.dart';
import '../turn/rejection_reason.dart';
import 'finished_phase.dart';
import 'paused_phase.dart';
import 'session_phase.dart';

/// The game is being played and the clock runs.
///
/// It keeps the time played before the last start or resume, and when that
/// happened, so the time is computed when someone asks for it.
final class PlayingPhase implements ISessionPhase {
  const PlayingPhase(this._playedBefore, this._since);

  final Duration _playedBefore;
  final DateTime _since;

  @override
  Result<void, RejectionReason> checkMoveAllowed() => const Success(null);

  @override
  @useResult
  ISessionPhase afterTurn(GameOutcome outcome, DateTime at) =>
      outcome == GameOutcome.inProgress
      ? this
      : FinishedPhase(playedTime(at), outcome);

  @override
  @useResult
  Result<ISessionPhase, RejectionReason> pause(DateTime at) =>
      Success(PausedPhase(playedTime(at)));

  /// Resuming a game in play changes nothing.
  @override
  @useResult
  Result<ISessionPhase, RejectionReason> resume(DateTime at) => Success(this);

  @override
  bool isPaused() => false;

  /// If the clock went back (for example, the user changed the device's
  /// time), the time since the start counts as zero instead of negative.
  @override
  Duration playedTime(DateTime at) => at.isBefore(_since)
      ? _playedBefore
      : _playedBefore + at.difference(_since);
}
