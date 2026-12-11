import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/app_error.dart';
import '../shared/clock.dart';
import '../shared/command_service.dart';
import 'active_game_response.dart';
import 'active_game_support.dart';
import 'apply_move.dart';
import 'finished_game_recorder.dart';
import 'game_session_repository.dart';

/// Plays a move in the active game. When the move ends the game, its
/// result goes to the progress and the saved game is deleted.
final class ApplyMoveUseCase<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements ICommandService<ApplyMove<TMove>, ActiveGameResponse<TState>> {
  ApplyMoveUseCase(this._sessions, this._recorder, this._clock);

  final IGameSessionRepository<TCell, TMove, TState> _sessions;
  final FinishedGameRecorder<TCell, TMove, TState> _recorder;
  final IClock _clock;

  /// A rejected move (against the rules or in a paused game) changes
  /// nothing and fails with the reason's code.
  ///
  /// When recording the result of a finished game failed, that game is
  /// still the active one: sending the command again retries the
  /// recording instead of playing, so the result is never lost.
  @override
  Future<Result<ActiveGameResponse<TState>, AppError>> execute(
    ApplyMove<TMove> command,
  ) async {
    switch (await requireActiveGame(_sessions)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final session):
        final now = _clock.now();
        var events = const <GameEvent>[];
        if (session.result() case Empty()) {
          switch (session.play(command.move, now)) {
            case Failure(:final error):
              return Failure(AppError.rejected(error));
            case Success(value: final turn):
              events = turn.events;
          }
        }
        return switch (await _recorder.persist(session)) {
          Failure(:final error) => Failure(error),
          Success() => Success(
            describeActiveGame(session, now, events: events),
          ),
        };
    }
  }
}
