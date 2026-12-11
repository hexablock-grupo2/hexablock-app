import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../capabilities/game_event_listener.dart';
import '../capabilities/random_seeded.dart';
import '../capabilities/redoable.dart';
import '../capabilities/timed.dart';
import '../capabilities/undoable.dart';
import '../contracts/game_state.dart';
import '../contracts/star_rating.dart';
import '../shared/game_id.dart';
import '../shared/game_outcome.dart';
import '../shared/level_id.dart';
import '../turn/game_snapshot.dart';
import '../turn/played_turn.dart';
import '../turn/rejection_reason.dart';
import 'game_engine.dart';
import 'game_result.dart';
import 'move_history.dart';
import 'move_record.dart';
import 'paused_phase.dart';
import 'playing_phase.dart';
import 'session_phase.dart';
import 'undo_policy.dart';
import 'variant_capabilities.dart';

/// One game of one variant, from the first move to the result.
///
/// It keeps the current snapshot and asks its phase (State) whether a move,
/// a pause or a resume is allowed. Undo, redo and the stopwatch are optional
/// capabilities: the session offers them only when its variant has them, so
/// nobody has to ask which variant it is.
///
/// Mutable: it is the one place where a game changes over time.
final class GameSession<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
> {
  /// A new game that starts at [startedAt], with the engine's initial
  /// snapshot.
  GameSession.start({
    required GameId gameId,
    required Optional<LevelId> levelId,
    required GameEngine<TCell, TMove, TState> engine,
    required IRandomSeeded random,
    required VariantCapabilities capabilities,
    required Optional<IStarRating> starRating,
    required DateTime startedAt,
  }) : this._(
         gameId,
         levelId,
         engine,
         random,
         capabilities,
         starRating,
         engine.start(),
         PlayingPhase(Duration.zero, startedAt),
       );

  /// A saved game, continued from [snapshot] after [played] of play. It
  /// starts paused, so the clock waits for the player. The undo history is
  /// not saved, so nothing can be undone at first.
  ///
  /// Only games in progress are saved, so it throws [ArgumentError] when
  /// [snapshot] is already over.
  GameSession.restore({
    required GameId gameId,
    required Optional<LevelId> levelId,
    required GameEngine<TCell, TMove, TState> engine,
    required IRandomSeeded random,
    required VariantCapabilities capabilities,
    required Optional<IStarRating> starRating,
    required GameSnapshot<TState> snapshot,
    required Duration played,
  }) : this._(
         gameId,
         levelId,
         engine,
         random,
         capabilities,
         starRating,
         _inProgress(snapshot),
         PausedPhase(played),
       );

  GameSession._(
    this._gameId,
    this._levelId,
    this._engine,
    this._random,
    VariantCapabilities capabilities,
    this._starRating,
    this._current,
    this._phase,
  ) {
    if (capabilities.undo case Present(value: final policy)) {
      final history = MoveHistory<TMove, TState>(policy);
      _undoable = Optional.of(_SessionUndo(this, history, policy));
      if (capabilities.redo) {
        _redoable = Optional.of(_SessionRedo(this, history));
      }
      _history = Optional.of(history);
    }
    if (capabilities.timed) {
      _timed = Optional.of(_SessionTimer(this));
    }
  }

  static GameSnapshot<S> _inProgress<S>(GameSnapshot<S> snapshot) {
    if (snapshot.outcome != GameOutcome.inProgress) {
      throw ArgumentError.value(
        snapshot.outcome,
        'snapshot',
        'is already over: only games in progress are saved',
      );
    }
    return snapshot;
  }

  /// Why undo is refused when there is no move to undo.
  static const RejectionReason nothingToUndo = RejectionReason(
    'nothing-to-undo',
  );

  /// Why redo is refused when there is no undone move to redo.
  static const RejectionReason nothingToRedo = RejectionReason(
    'nothing-to-redo',
  );

  /// Why undo is refused when the player already used every undo the
  /// variant allows in one game.
  static const RejectionReason noUndosLeft = RejectionReason('no-undos-left');

  final GameId _gameId;
  final Optional<LevelId> _levelId;
  final GameEngine<TCell, TMove, TState> _engine;

  /// The generator the rules and the piece source use. The session only
  /// reads its seed, to save it with the game.
  final IRandomSeeded _random;
  final Optional<IStarRating> _starRating;

  GameSnapshot<TState> _current;
  ISessionPhase _phase;
  Optional<MoveHistory<TMove, TState>> _history = const Optional.empty();
  Optional<IUndoable> _undoable = const Optional.empty();
  Optional<IRedoable> _redoable = const Optional.empty();
  Optional<ITimed> _timed = const Optional.empty();
  Optional<GameResult> _result = const Optional.empty();

  /// The level being played, or empty for the endless variants: what
  /// "continue game" needs to find the same level again.
  Optional<LevelId> levelId() => _levelId;

  /// The game as it is now.
  GameSnapshot<TState> current() => _current;

  /// Plays [move] at [at]. Answers the scored turn, or why it was refused:
  /// the game is paused or over, or the rules rejected the move.
  @useResult
  Result<PlayedTurn<TState>, RejectionReason> play(TMove move, DateTime at) {
    if (_phase.checkMoveAllowed() case Failure(:final error)) {
      return Failure(error);
    }
    final before = _current;
    final played = _engine.play(before, move, _phase.playedTime(at));
    if (played case Success(value: final turn)) {
      _current = turn.snapshot;
      if (_history case Present(value: final history)) {
        history.record(MoveRecord(move, before, turn.snapshot));
      }
      _phase = _phase.afterTurn(turn.snapshot.outcome, at);
      if (turn.snapshot.outcome != GameOutcome.inProgress) {
        _result = Optional.of(_finalResult());
      }
    }
    return played;
  }

  /// Whether [move] would be accepted now, or why not: the game is paused or
  /// over, or the rules do not allow it. Nothing is played and nothing
  /// changes.
  @useResult
  Result<void, RejectionReason> check(TMove move) =>
      switch (_phase.checkMoveAllowed()) {
        Failure(:final error) => Failure(error),
        Success() => _engine.check(_current, move),
      };

  /// Pauses the game at [at], or answers why not (it is over). Pausing a
  /// paused game changes nothing.
  @useResult
  Result<void, RejectionReason> pause(DateTime at) => _moveTo(_phase.pause(at));

  /// Resumes the game at [at], or answers why not (it is over). Resuming a
  /// game in play changes nothing.
  @useResult
  Result<void, RejectionReason> resume(DateTime at) =>
      _moveTo(_phase.resume(at));

  bool isPaused() => _phase.isPaused();

  /// Undo, when the variant has it.
  Optional<IUndoable> undoable() => _undoable;

  /// Redo, when the variant has it.
  Optional<IRedoable> redoable() => _redoable;

  /// The stopwatch, when the variant has one.
  Optional<ITimed> timed() => _timed;

  /// How the game ended, or empty while it is still being played.
  Optional<GameResult> result() => _result;

  /// The seed to save with the game for "continue game": a session restored
  /// with it gets the same random numbers this one would get next, so
  /// closing and opening the app does not change the next piece.
  int seedToContinue() => _random.seed();

  /// Adds [listener] to the ones notified of every event of this game.
  void addListener(IGameEventListener listener) =>
      _engine.addListener(listener);

  Result<void, RejectionReason> _moveTo(
    Result<ISessionPhase, RejectionReason> next,
  ) {
    switch (next) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final phase):
        _phase = phase;
        return const Success(null);
    }
  }

  /// Undo and redo are allowed only when a move would be: not while paused,
  /// and not once the game is over.
  Result<void, RejectionReason> _checkMovesCanChange() =>
      _phase.checkMoveAllowed();

  /// Goes to [snapshot] for an undo or a redo. The board and the score come
  /// from the snapshot, but the counters keep going up: undoing and redoing
  /// count as moves, so they are not free for the stars, and an undo is
  /// counted as used ([isUndo]), so it is not given back.
  Result<void, RejectionReason> _goBackTo(
    Optional<GameSnapshot<TState>> snapshot,
    RejectionReason whenEmpty, {
    required bool isUndo,
  }) {
    switch (snapshot) {
      case Empty():
        return Failure(whenEmpty);
      case Present(value: final target):
        _current = GameSnapshot(
          state: target.state,
          score: target.score,
          outcome: target.outcome,
          moves: _current.moves + 1,
          undos: isUndo ? _current.undos + 1 : _current.undos,
        );
        return const Success(null);
    }
  }

  GameResult _finalResult() => GameResult(
    gameId: _gameId,
    levelId: _levelId,
    outcome: _current.outcome,
    score: _current.score,
    stars: switch (_starRating) {
      Present(value: final rating) => Optional.of(rating.rate(_current.score)),
      Empty() => const Optional.empty(),
    },
  );
}

/// The session's undo, offered only to variants with undo.
final class _SessionUndo<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements IUndoable {
  _SessionUndo(this._session, this._history, this._policy);

  final GameSession<TCell, TMove, TState> _session;
  final MoveHistory<TMove, TState> _history;
  final UndoPolicy _policy;

  @override
  bool canUndo() =>
      _session._checkMovesCanChange().isSuccess &&
      _hasUndosLeft() &&
      _history.canUndo();

  /// Refused while paused or once the game is over, when every undo of the
  /// game is used, or when there is no move to undo.
  @override
  @useResult
  Result<void, RejectionReason> undo() {
    if (_session._checkMovesCanChange() case Failure(:final error)) {
      return Failure(error);
    }
    if (!_hasUndosLeft()) {
      return const Failure(GameSession.noUndosLeft);
    }
    return _session._goBackTo(
      _history.undo(),
      GameSession.nothingToUndo,
      isUndo: true,
    );
  }

  bool _hasUndosLeft() => _policy.canUndoAgain(_session._current.undos);
}

/// The session's redo, offered only to variants with redo.
final class _SessionRedo<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements IRedoable {
  _SessionRedo(this._session, this._history);

  final GameSession<TCell, TMove, TState> _session;
  final MoveHistory<TMove, TState> _history;

  @override
  bool canRedo() =>
      _session._checkMovesCanChange().isSuccess && _history.canRedo();

  @override
  @useResult
  Result<void, RejectionReason> redo() {
    if (_session._checkMovesCanChange() case Failure(:final error)) {
      return Failure(error);
    }
    return _session._goBackTo(
      _history.redo(),
      GameSession.nothingToRedo,
      isUndo: false,
    );
  }
}

/// The session's stopwatch, offered only to timed variants.
final class _SessionTimer<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>
>
    implements ITimed {
  _SessionTimer(this._session);

  final GameSession<TCell, TMove, TState> _session;

  @override
  Duration elapsed(DateTime at) => _session._phase.playedTime(at);
}
