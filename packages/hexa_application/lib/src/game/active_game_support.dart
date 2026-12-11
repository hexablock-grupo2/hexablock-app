import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/app_error.dart';
import 'active_game_response.dart';
import 'game_session_repository.dart';

// Steps shared by the game use cases. Not exported: only this package
// uses them.

/// The saved game, or [AppError.noActiveGame] when there is none: a game
/// command needs a game.
Future<Result<GameSession<TCell, TMove, TState>, AppError>> requireActiveGame<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>(IGameSessionRepository<TCell, TMove, TState> sessions) async =>
    switch (await sessions.findActive()) {
      Failure(:final error) => Failure(error),
      Success(value: Present(value: final session)) => Success(session),
      Success(value: Empty()) => const Failure(AppError.noActiveGame()),
    };

/// [session] at [at] as immutable values for the screen, with the [events]
/// of the turn just played, if any.
ActiveGameResponse<TState> describeActiveGame<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>(
  GameSession<TCell, TMove, TState> session,
  DateTime at, {
  List<GameEvent> events = const [],
}) => ActiveGameResponse(
  levelId: session.levelId(),
  snapshot: session.current(),
  paused: session.isPaused(),
  playedTime: switch (session.timed()) {
    Present(value: final timer) => Optional.of(timer.elapsed(at)),
    Empty() => const Optional.empty(),
  },
  canUndo: switch (session.undoable()) {
    Present(value: final undo) => undo.canUndo(),
    Empty() => false,
  },
  canRedo: switch (session.redoable()) {
    Present(value: final redo) => redo.canRedo(),
    Empty() => false,
  },
  result: session.result(),
  events: events,
);
