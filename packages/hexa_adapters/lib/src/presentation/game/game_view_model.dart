import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../mappers/board_view_mapper.dart';
import '../mappers/game_panel_mapper.dart';
import '../mappers/gesture_to_move_mapper.dart';
import '../mappers/idle_hint_mapper.dart';
import '../mappers/turn_animation_mapper.dart';
import '../observable_view_model.dart';
import '../presentation_errors.dart';
import '../views/allowed_gestures.dart';
import '../views/board_gesture.dart';
import '../views/game_message_view.dart';
import '../views/game_screen_state.dart';
import '../views/idle_hint.dart';
import '../views/turn_animation.dart';
import '../../catalog/variant_descriptor.dart';
import 'game_use_cases.dart';
import 'game_view_model_contract.dart';
import 'gesture_check.dart';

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
    required this._animations,
    required this._hints,
    required this._clock,
  }) : _state = GameScreenState.initial(_variant, _clock.now()),
       _gestureCheck = GestureCheck(_useCases.checkMoves, _gestures);

  /// The key of the message that tells the points a move won.
  static const String pointsGainedKey = 'message.pointsGained';

  final VariantDescriptor _variant;
  final GameUseCases<TMove, TState> _useCases;
  final BoardViewMapper<TCell> _board;
  final IGestureToMoveMapper<TMove, TState> _gestures;
  final IGamePanelMapper<TState> _panel;
  final ITurnAnimationMapper<TState> _animations;
  final IIdleHintMapper<TState> _hints;
  final IClock _clock;
  final GestureCheck<TMove, TState> _gestureCheck;

  GameScreenState _state;

  /// The variant's own state of the game on screen, which the gesture
  /// mapper reads. Empty until a game is loaded.
  Optional<TState> _gameState = const Optional.empty();

  /// Whether a pause came in while an action was running.
  bool _pauseRequested = false;

  /// Whether the action running is a pause, or the pause that ends an action.
  bool _pauseRunning = false;

  @override
  GameScreenState get state => _state;

  @override
  Future<Result<GameScreenState, AppError>> start(Optional<LevelId> level) =>
      _perform(
        () => _useCases.start.execute(StartGame(level)),
        showsGain: false,
      );

  @override
  Future<Result<GameScreenState, AppError>> continueGame() =>
      _perform(() async {
        switch (await _useCases.getActive.execute(const GetActiveGame())) {
          case Failure(:final error):
            return Failure(error);
          case Success(value: Present(value: final response)):
            return Success(response);
          case Success(value: Empty()):
            return const Failure(AppError.noActiveGame());
        }
      }, showsGain: false);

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
          showsGain: true,
          keepSelection: _isTurnOfSelected(gesture),
        );
    }
  }

  @override
  Future<Result<GameScreenState, AppError>> undo() => _perform(
    () => _useCases.undo.execute(const UndoMove()),
    showsGain: false,
  );

  @override
  Future<Result<GameScreenState, AppError>> redo() =>
      _perform(() => _useCases.redo.execute(const RedoMove()), showsGain: true);

  /// While another action runs it answers `busy`, but remembers the request:
  /// the game is paused once that action ends, so a pause from the app
  /// lifecycle is never lost. When that action is a pause itself, asking
  /// again changes nothing, so the game is paused only once.
  @override
  Future<Result<GameScreenState, AppError>> pause() async {
    if (_state.busy) {
      if (!_pauseRunning) {
        _pauseRequested = true;
      }
      return const Failure(PresentationErrors.busy);
    }
    _pauseRunning = true;
    try {
      return await _perform(
        () => _useCases.setPaused.execute(const SetPaused(true)),
        showsGain: false,
      );
    } finally {
      _pauseRunning = false;
    }
  }

  /// Also cancels a pause that was waiting for the running action to end.
  @override
  Future<Result<GameScreenState, AppError>> resume() {
    _pauseRequested = false;
    return _perform(
      () => _useCases.setPaused.execute(const SetPaused(false)),
      showsGain: false,
    );
  }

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
      _state = _state.copyWith(
        selectedTray: index,
        panel: _panel.toPanel(current, index),
      );
      notifyListeners();
    }
  }

  /// The hint comes from what the game said it would allow after the last
  /// action. A hint must never stop a game, so a mapper that fails shows
  /// none.
  @override
  IdleHint idleHint() {
    if (_state.busy || _state.paused || _state.finished) {
      return IdleHint.none;
    }
    try {
      return switch (_gameState) {
        Present(value: final current) => _hints.toHint(current, _state.allowed),
        Empty() => IdleHint.none,
      };
    } catch (_) {
      return IdleHint.none;
    }
  }

  /// Whether [gesture] turns the tray item that is selected. Turning does not
  /// use up the piece, so the player can turn it and then place it.
  bool _isTurnOfSelected(BoardGesture gesture) =>
      gesture is RotateTrayItem &&
      _state.selectedTray == Optional.of(gesture.trayIndex);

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
  ///
  /// [keepSelection] keeps the tray selection after the action, as long as
  /// the tray still has an item at that place.
  ///
  /// Before the new game is shown, its rules are asked which gestures they
  /// would accept.
  ///
  /// If a pause came in meanwhile, the game is paused before this returns,
  /// whatever the action answered.
  Future<Result<GameScreenState, AppError>> _perform(
    Future<Result<ActiveGameResponse<TState>, AppError>> Function() action, {
    required bool showsGain,
    bool keepSelection = false,
  }) async {
    if (_state.busy) {
      return const Failure(PresentationErrors.busy);
    }
    final selected = keepSelection
        ? _state.selectedTray
        : const Optional<int>.empty();
    _state = _state.copyWith(busy: true);
    notifyListeners();
    final Result<ActiveGameResponse<TState>, AppError> answer;
    try {
      answer = await action();
    } catch (_) {
      _showWithoutAnswer(await _pauseIfRequested(), const AllowedGestures());
      rethrow;
    }
    final paused = await _pauseIfRequested();
    switch (answer) {
      case Failure(:final error):
        // A refusal changes nothing, so what was allowed still is. After any
        // other failure the game may not be the one on screen.
        _showWithoutAnswer(
          paused,
          error.isRefusal ? _state.allowed : const AllowedGestures(),
        );
        return Failure(error);
      case Success(value: final response):
        final gained = showsGain
            ? response.snapshot.score.points - _state.score
            : 0;
        var shown = _latest(response, paused);
        var allowed = await _allowedIn(shown);
        // The app may have been hidden while the moves were checked.
        final pausedLater = await _pauseIfRequested();
        if (pausedLater.isPresent) {
          shown = _latest(shown, pausedLater);
          allowed = const AllowedGestures();
        }
        // Before the game on screen is replaced: the animation starts there.
        final animation = _animationOf(shown);
        _gameState = Optional.of(shown.snapshot.state);
        _state = _describe(
          shown,
          gained > 0 ? gained : 0,
          selected,
          animation,
          allowed,
        );
        notifyListeners();
        return Success(_state);
    }
  }

  /// The answer of the pause that followed [response], or [response] when
  /// there was no pause.
  ActiveGameResponse<TState> _latest(
    ActiveGameResponse<TState> response,
    Optional<ActiveGameResponse<TState>> paused,
  ) => switch (paused) {
    Present(value: final afterPause) => afterPause,
    Empty() => response,
  };

  /// What the game in [response] would say to each gesture. While it is
  /// paused or over it refuses them all, so it is not asked.
  Future<AllowedGestures> _allowedIn(
    ActiveGameResponse<TState> response,
  ) async {
    final snapshot = response.snapshot;
    if (response.paused || snapshot.outcome != GameOutcome.inProgress) {
      return const AllowedGestures();
    }
    return _gestureCheck.ask(
      _board.map(snapshot.state.board()),
      _panel.toPanel(snapshot.state, const Optional.empty()).tray,
      snapshot.state,
    );
  }

  /// How the turn in [response] is shown, starting from the game on screen.
  /// Empty when it is the answer to something else, such as a pause, or when
  /// the screen missed the move before it because saving it failed. Also
  /// empty when drawing it fails: a picture must never stop a game.
  Optional<TurnAnimation> _animationOf(ActiveGameResponse<TState> response) {
    final followsTheScreen = response.snapshot.moves == _state.moves + 1;
    if (response.events.isEmpty || !followsTheScreen) {
      return const Optional.empty();
    }
    try {
      return switch (_gameState) {
        Present(value: final before) => Optional.of(
          _animations.toAnimation(
            before,
            response.events,
            response.snapshot.state,
          ),
        ),
        Empty() => const Optional.empty(),
      };
    } catch (_) {
      return const Optional.empty();
    }
  }

  /// Pauses the game when a pause was asked for during the action. Its
  /// failure is ignored: when the action ended the game there is nothing
  /// left to pause.
  Future<Optional<ActiveGameResponse<TState>>> _pauseIfRequested() async {
    if (!_pauseRequested) {
      return const Optional.empty();
    }
    _pauseRequested = false;
    // A pause asked for while this one runs is already being answered.
    _pauseRunning = true;
    try {
      return switch (await _useCases.setPaused.execute(const SetPaused(true))) {
        Success(value: final response) => Optional.of(response),
        Failure() => const Optional.empty(),
      };
    } finally {
      _pauseRunning = false;
    }
  }

  /// Ends an action that gave no new game: the screen keeps what it shows,
  /// except that it is paused when [paused] says so, and that [allowed] is
  /// what is known of the gestures while it is not.
  void _showWithoutAnswer(
    Optional<ActiveGameResponse<TState>> paused,
    AllowedGestures allowed,
  ) {
    switch (paused) {
      case Present(value: final response):
        _gameState = Optional.of(response.snapshot.state);
        _state = _describe(response, 0, _state.selectedTray);
      case Empty():
        _state = _state.copyWith(busy: false, allowed: allowed);
    }
    notifyListeners();
  }

  /// The screen state for [response]. The tray selection is cleared,
  /// because the tray changed, unless [selected] names an item the new tray
  /// still has. [animation] is how the turn just played is shown, if any,
  /// and [allowed] what the game would say to the next gesture.
  GameScreenState _describe(
    ActiveGameResponse<TState> response,
    int gained,
    Optional<int> selected, [
    Optional<TurnAnimation> animation = const Optional.empty(),
    AllowedGestures allowed = const AllowedGestures(),
  ]) {
    final snapshot = response.snapshot;
    final finished = snapshot.outcome != GameOutcome.inProgress;
    final plain = _panel.toPanel(snapshot.state, const Optional.empty());
    final kept = switch (selected) {
      Present(value: final index) =>
        index >= 0 && index < plain.tray.items.length
            ? selected
            : const Optional<int>.empty(),
      Empty() => const Optional<int>.empty(),
    };
    return GameScreenState(
      gameId: _variant.gameId,
      levelId: response.levelId,
      board: _board.map(snapshot.state.board()),
      panel: kept.isPresent ? _panel.toPanel(snapshot.state, kept) : plain,
      selectedTray: kept,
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
      animation: animation,
      allowed: allowed,
    );
  }
}
