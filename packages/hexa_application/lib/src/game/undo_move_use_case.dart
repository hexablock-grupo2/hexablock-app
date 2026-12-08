import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/app_error.dart';
import '../shared/clock.dart';
import '../shared/command_service.dart';
import 'active_game_response.dart';
import 'active_game_support.dart';
import 'game_session_repository.dart';
import 'undo_move.dart';

/// Undoes the last move of the active game and saves it. Undoing never
/// ends a game.
final class UndoMoveUseCase<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements ICommandService<UndoMove, ActiveGameResponse<TState>> {
  UndoMoveUseCase(this._sessions, this._clock);

  final IGameSessionRepository<TCell, TMove, TState> _sessions;
  final IClock _clock;

  /// The failure when the variant has no undo at all.
  static const AppError unavailable = AppError(
    'undo-unavailable',
    'This game has no undo.',
  );

  @override
  Future<Result<ActiveGameResponse<TState>, AppError>> execute(
    UndoMove command,
  ) async {
    switch (await requireActiveGame(_sessions)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final session):
        switch (session.undoable()) {
          case Empty():
            return const Failure(unavailable);
          case Present(value: final undo):
            if (undo.undo() case Failure(:final error)) {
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
