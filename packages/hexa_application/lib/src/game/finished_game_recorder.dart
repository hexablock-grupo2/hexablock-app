import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../progress/progress_repository.dart';
import '../shared/app_error.dart';
import 'game_session_repository.dart';

/// What happens to a game after a move: an internal step of playing, not a
/// use case, so no screen can ask for it on its own.
///
/// A game that goes on is saved. A finished game has its result recorded
/// in the progress first, and only then is the saved game deleted, so a
/// failure in between never loses the result. Recording the same result
/// twice changes nothing (the progress keeps the best), so a failed
/// recording can simply be retried. Each variant gets its own recorder
/// with its own progress model (high score or levels).
final class FinishedGameRecorder<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
> {
  FinishedGameRecorder(this._sessions, this._progress, this._model);

  final IGameSessionRepository<TCell, TMove, TState> _sessions;
  final IProgressRepository _progress;
  final IProgressModel _model;

  /// Saves [session], or records its result and deletes it when it is
  /// over. When recording fails, nothing is deleted: the finished game
  /// stays active in memory, ready to retry, and the saved copy on the
  /// device is still the one before the last move.
  @useResult
  Future<Result<void, AppError>> persist(
    GameSession<TCell, TMove, TState> session,
  ) async {
    switch (session.result()) {
      case Empty():
        return _sessions.save(session);
      case Present(value: final result):
        if (await _record(result) case Failure(:final error)) {
          return Failure(error);
        }
        return _sessions.delete();
    }
  }

  Future<Result<void, AppError>> _record(GameResult result) async {
    switch (await _progress.load(result.gameId)) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final progress):
        return _progress.save(_model.record(progress, result));
    }
  }
}
