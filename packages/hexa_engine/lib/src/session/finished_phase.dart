import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/game_outcome.dart';
import '../turn/rejection_reason.dart';
import 'session_phase.dart';

/// The game is over, with a victory or a defeat: no moves, no pause, and the
/// clock is stopped for good.
final class FinishedPhase implements ISessionPhase {
  const FinishedPhase(this._played, this.outcome);

  /// Why a move, a pause or a resume is refused once the game is over.
  static const RejectionReason gameFinished = RejectionReason('game-finished');

  final Duration _played;

  /// How the game ended.
  final GameOutcome outcome;

  @override
  Result<void, RejectionReason> checkMoveAllowed() =>
      const Failure(gameFinished);

  /// The game is already over, so nothing changes.
  @override
  @useResult
  ISessionPhase afterTurn(GameOutcome outcome, DateTime at) => this;

  @override
  @useResult
  Result<ISessionPhase, RejectionReason> pause(DateTime at) =>
      const Failure(gameFinished);

  @override
  @useResult
  Result<ISessionPhase, RejectionReason> resume(DateTime at) =>
      const Failure(gameFinished);

  @override
  bool isPaused() => false;

  @override
  Duration playedTime(DateTime at) => _played;
}
