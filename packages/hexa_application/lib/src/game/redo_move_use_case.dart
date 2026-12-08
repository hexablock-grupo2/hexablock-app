import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/app_error.dart';
import '../shared/clock.dart';
import '../shared/command_service.dart';
import 'active_game_response.dart';
import 'active_game_support.dart';
import 'game_session_repository.dart';
import 'redo_move.dart';

/// Plays again the last undone move of the active game and saves it.
///
/// Redoing never ends a game: only a move that did not end the game can be
/// undone (a finished game cannot be undone), so redoing it cannot end it
/// either.
final class RedoMoveUseCase<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements ICommandService<RedoMove, ActiveGameResponse<TState>> {
  RedoMoveUseCase(this._sessions, this._clock);

  final IGameSessionRepository<TCell, TMove, TState> _sessions;
  final IClock _clock;

  /// The failure when the variant has no redo at all.
  static const AppError unavailable = AppError(
    'redo-unavailable',
    'This game has no redo.',
  );

  @override
  Future<Result<ActiveGameResponse<TState>, AppError>> execute(
    RedoMove command,
  ) async {
    switch (await requireActiveGame(_sessions)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final session):
        switch (session.redoable()) {
          case Empty():
            return const Failure(unavailable);
          case Present(value: final redo):
            if (redo.redo() case Failure(:final error)) {
              return Failure(AppError.rejected(error));
            }
        }
        return switch (await _sessions.save(session)) {
          Failure(:final error) => Failure(error),
          Success() => Success(describeActiveGame(session, _clock.now())),
        };
    }
  }
}
