import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/app_error.dart';
import '../shared/clock.dart';
import '../shared/command_service.dart';
import 'active_game_response.dart';
import 'active_game_support.dart';
import 'game_session_repository.dart';
import 'set_paused.dart';

/// Pauses or resumes the active game and saves it. The stopwatch does not
/// count the time in pause.
final class SetPausedUseCase<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements ICommandService<SetPaused, ActiveGameResponse<TState>> {
  SetPausedUseCase(this._sessions, this._clock);

  final IGameSessionRepository<TCell, TMove, TState> _sessions;
  final IClock _clock;

  /// Pausing a paused game, or resuming one in play, changes nothing. A
  /// finished game cannot be paused or resumed.
  @override
  Future<Result<ActiveGameResponse<TState>, AppError>> execute(
    SetPaused command,
  ) async {
    switch (await requireActiveGame(_sessions)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final session):
        final now = _clock.now();
        final changed = command.paused
            ? session.pause(now)
            : session.resume(now);
        if (changed case Failure(:final error)) {
          return Failure(AppError.rejected(error));
        }
        return switch (await _sessions.save(session)) {
          Failure(:final error) => Failure(error),
          Success() => Success(describeActiveGame(session, now)),
        };
    }
  }
}
