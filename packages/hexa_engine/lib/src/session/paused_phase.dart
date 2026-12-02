import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/game_outcome.dart';
import '../turn/rejection_reason.dart';
import 'playing_phase.dart';
import 'session_phase.dart';

/// The game is paused: no moves, and the clock is stopped.
final class PausedPhase implements ISessionPhase {
  const PausedPhase(this._played);

  /// Why a move is refused while the game is paused.
  static const RejectionReason gamePaused = RejectionReason('game-paused');

  final Duration _played;

  @override
  Result<void, RejectionReason> checkMoveAllowed() => const Failure(gamePaused);

  /// No turn can be played while paused, so nothing changes.
  @override
  @useResult
  ISessionPhase afterTurn(GameOutcome outcome, DateTime at) => this;

  /// Pausing a paused game changes nothing.
  @override
  @useResult
  Result<ISessionPhase, RejectionReason> pause(DateTime at) => Success(this);

  @override
  @useResult
  Result<ISessionPhase, RejectionReason> resume(DateTime at) =>
      Success(PlayingPhase(_played, at));

  @override
  bool isPaused() => true;

  @override
  Duration playedTime(DateTime at) => _played;
}
