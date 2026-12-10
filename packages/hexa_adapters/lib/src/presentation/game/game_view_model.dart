import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../mappers/board_view_mapper.dart';
import '../mappers/game_panel_mapper.dart';
import '../mappers/gesture_to_move_mapper.dart';
import '../observable_view_model.dart';
import '../presentation_errors.dart';
import '../views/board_gesture.dart';
import '../views/game_message_view.dart';
import '../views/game_screen_state.dart';
import '../views/panel_view.dart';
import '../../catalog/variant_descriptor.dart';
import 'game_use_cases.dart';
import 'game_view_model_contract.dart';

/// The game view model for every variant. It knows no variant: what is
/// particular to one comes in through the mappers and the use cases.
///
/// Only one action runs at a time. While it runs, [state] is `busy` and
/// every other action answers `busy`.
///
/// Bounded generics: `TCell extends Object` and `TMove extends Object` match
/// the mappers; `TState extends IGameState<TCell>` lets it draw the board of
/// any state.
final class GameViewModel<
  TCell extends Object,
  TMove extends Object,
  TState extends IGameState<TCell>
>
    extends ObservableViewModel
    implements IGameViewModel {
  GameViewModel({
    required this._variant,
    required this._useCases,
    required this._board,
    required this._gestures,
    required this._panel,
    required this._clock,
  }) : _state = GameScreenState.initial(_variant, _clock.now());

  /// The key of the message that tells the points a move won.
  static const String pointsGainedKey = 'message.pointsGained';

  final VariantDescriptor _variant;
  final GameUseCases<TMove, TState> _useCases;
  final BoardViewMapper<TCell> _board;
  final IGestureToMoveMapper<TMove, TState> _gestures;
  final IGamePanelMapper<TState> _panel;
  final IClock _clock;

  GameScreenState _state;

  /// The variant's own state of the game on screen, which the gesture
  /// mapper reads. Empty until a game is loaded.
  Optional<TState> _gameState = const Optional.empty();

  @override
  GameScreenState get state => _state;

  @override
  Future<Result<GameScreenState, AppError>> start(Optional<LevelId> level) =>
      _perform(
        () => _useCases.start.execute(StartGame(level)),
        level: level,
        showsGain: false,
      );

  @override
  Future<Result<GameScreenState, AppError>> continueGame() => _perform(
    () async {
      switch (await _useCases.getActive.execute(const GetActiveGame())) {
        case Failure(:final error):
          return Failure(error);
        case Success(value: Present(value: final response)):
          return Success(response);
        case Success(value: Empty()):
          return const Failure(AppError.noActiveGame());
      }
    },
    // The saved game does not say which level it is.
    level: const Optional.empty(),
    showsGain: false,
  );

  @override
  Future<Result<GameScreenState, AppError>> play(BoardGesture gesture) {
    if (_state.busy) {
      return Future.value(const Failure(PresentationErrors.busy));
    }
    final TState current;
    switch (_gameState) {
      case Empty():
        return Future.value(const Failure(AppError.noActiveGame()));
      case Present(value: final value):
        current = value;
    }
    if (_state.finished) {
      return Future.value(const Failure(PresentationErrors.gestureIgnored));
    }
    switch (_gestures.toMove(_withSelectedItem(gesture), current)) {
      case Empty():
        return Future.value(const Failure(PresentationErrors.gestureIgnored));
      case Present(value: final move):
        return _perform(
          () => _useCases.applyMove.execute(ApplyMove<TMove>(move)),
          level: _state.levelId,
          showsGain: true,
        );
    }
  }

  @override
  Future<Result<GameScreenState, AppError>> undo() => _perform(
    () => _useCases.undo.execute(const UndoMove()),
    level: _state.levelId,
    showsGain: false,
  );

  @override
  Future<Result<GameScreenState, AppError>> redo() => _perform(
    () => _useCases.redo.execute(const RedoMove()),
    level: _state.levelId,
    showsGain: true,
  );

  @override
  Future<Result<GameScreenState, AppError>> pause() => _perform(
    () => _useCases.setPaused.execute(const SetPaused(true)),
    level: _state.levelId,
    showsGain: false,
  );

  @override
  Future<Result<GameScreenState, AppError>> resume() => _perform(
    () => _useCases.setPaused.execute(const SetPaused(false)),
    level: _state.levelId,
    showsGain: false,
  );

  @override
  void selectTrayItem(Optional<int> index) {
    if (_state.busy || _state.finished || _state.selectedTray == index) {
      return;
    }
    if (index case Present(value: final position)) {
      if (position < 0 || position >= _state.panel.tray.items.length) {
        return;
      }
    }
    if (_gameState case Present(value: final current)) {
      _state = _rebuild(
        selectedTray: index,
        panel: _panel.toPanel(current, index),
      );
      notifyListeners();
    }
  }

  /// A tap while a tray item is selected means placing that item there.
  BoardGesture _withSelectedItem(BoardGesture gesture) {
    if (gesture is TapCell) {
      if (_state.selectedTray case Present(value: final index)) {
        return PlaceTrayItem(index, gesture.q, gesture.r);
      }
    }
    return gesture;
  }

  /// Runs [action] as the only action in flight and shows what it answers.
  ///
  /// [showsGain] says whether the points the action won are reported:
  /// moves and redo do, starting, loading, undo and pausing do not.
  Future<Result<GameScreenState, AppError>> _perform(
    Future<Result<ActiveGameResponse<TState>, AppError>> Function() action, {
    required Optional<LevelId> level,
    required bool showsGain,
  }) async {
    if (_state.busy) {
      return const Failure(PresentationErrors.busy);
    }
    _state = _rebuild(busy: true);
    notifyListeners();
    final Result<ActiveGameResponse<TState>, AppError> answer;
    try {
      answer = await action();
    } catch (_) {
      _state = _rebuild(busy: false);
      notifyListeners();
      rethrow;
    }
    switch (answer) {
      case Failure(:final error):
        _state = _rebuild(busy: false);
        notifyListeners();
        return Failure(error);
      case Success(value: final response):
        final gained = showsGain
            ? response.snapshot.score.points - _state.score
            : 0;
        _gameState = Optional.of(response.snapshot.state);
        _state = _describe(response, level, gained > 0 ? gained : 0);
        notifyListeners();
        return Success(_state);
    }
  }

  /// The screen state for [response]. The tray selection is cleared,
  /// because the tray changed.
  GameScreenState _describe(
    ActiveGameResponse<TState> response,
    Optional<LevelId> level,
    int gained,
  ) {
    final snapshot = response.snapshot;
    final finished = snapshot.outcome != GameOutcome.inProgress;
    return GameScreenState(
      gameId: _variant.gameId,
      levelId: switch (response.result) {
        Present(value: GameResult(levelId: final finishedLevel))
            when finishedLevel.isPresent =>
          finishedLevel,
        _ => level,
      },
      board: _board.map(snapshot.state.board()),
      panel: _panel.toPanel(snapshot.state, const Optional.empty()),
      selectedTray: const Optional.empty(),
      score: snapshot.score.points,
      scoreGained: gained,
      moves: snapshot.moves,
      playedTime: response.playedTime,
      capturedAt: _clock.now(),
      timerRunning:
          response.playedTime.isPresent && !response.paused && !finished,
      paused: response.paused,
      outcome: snapshot.outcome,
      canUndo: response.canUndo,
      canRedo: response.canRedo,
      showUndo: _variant.hasUndo,
      showRedo: _variant.hasRedo,
      busy: false,
      message: gained > 0
          ? Optional.of(
              GameMessageView(pointsGainedKey, args: {'points': gained}),
            )
          : const Optional.empty(),
      result: response.result,
    );
  }

  /// The current state with only [busy], [selectedTray] or [panel] changed.
  GameScreenState _rebuild({
    bool? busy,
    Optional<int>? selectedTray,
    PanelView? panel,
  }) => GameScreenState(
    gameId: _state.gameId,
    levelId: _state.levelId,
    board: _state.board,
    panel: panel ?? _state.panel,
    selectedTray: selectedTray ?? _state.selectedTray,
    score: _state.score,
    scoreGained: _state.scoreGained,
    moves: _state.moves,
    playedTime: _state.playedTime,
    capturedAt: _state.capturedAt,
    timerRunning: _state.timerRunning,
    paused: _state.paused,
    outcome: _state.outcome,
    canUndo: _state.canUndo,
    canRedo: _state.canRedo,
    showUndo: _state.showUndo,
    showRedo: _state.showRedo,
    busy: busy ?? _state.busy,
    message: _state.message,
    result: _state.result,
  );
}
