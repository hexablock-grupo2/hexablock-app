import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// A board of three cells, one of them filled, in a game of any variant.
const BoardView threeCells = BoardView([
  CellView(q: 0, r: 0, color: Optional.of('red')),
  CellView(q: 1, r: 0),
  CellView(q: 0, r: 1),
]);

/// A game screen state with sensible defaults; each test changes only what it
/// is about.
GameScreenState buildState({
  String gameId = 'hexa-test',
  Optional<LevelId> levelId = const Optional.empty(),
  BoardView board = threeCells,
  PanelView panel = PanelView.empty,
  Optional<int> selectedTray = const Optional.empty(),
  int score = 0,
  int moves = 0,
  Optional<Duration> playedTime = const Optional.empty(),
  DateTime? capturedAt,
  bool timerRunning = false,
  bool paused = false,
  GameOutcome outcome = GameOutcome.inProgress,
  bool canUndo = false,
  bool canRedo = false,
  bool showUndo = false,
  bool showRedo = false,
  Optional<GameMessageView> message = const Optional.empty(),
  Optional<GameResult> result = const Optional.empty(),
  Optional<TurnAnimation> animation = const Optional.empty(),
  int scoreGained = 0,
  AllowedGestures allowed = const AllowedGestures(),
  bool busy = false,
}) => GameScreenState(
  gameId: GameId(gameId),
  levelId: levelId,
  board: board,
  panel: panel,
  selectedTray: selectedTray,
  score: score,
  scoreGained: scoreGained,
  moves: moves,
  playedTime: playedTime,
  capturedAt: capturedAt ?? DateTime(2026, 12, 12),
  timerRunning: timerRunning,
  paused: paused,
  outcome: outcome,
  canUndo: canUndo,
  canRedo: canRedo,
  showUndo: showUndo,
  showRedo: showRedo,
  busy: busy,
  message: message,
  result: result,
  animation: animation,
  allowed: allowed,
);

/// A finished game's result.
GameResult buildResult({
  String gameId = 'hexa-test',
  Optional<LevelId> levelId = const Optional.empty(),
  GameOutcome outcome = GameOutcome.victory,
  int points = 120,
  Optional<int> stars = const Optional.empty(),
}) => GameResult(
  gameId: GameId(gameId),
  levelId: levelId,
  outcome: outcome,
  score: Score(points),
  stars: stars,
);

/// A game view model that plays no rules: it remembers what the screen asked
/// and answers the state the test set.
class FakeGameViewModel extends ObservableViewModel implements IGameViewModel {
  FakeGameViewModel(this._state);

  GameScreenState _state;

  final List<Optional<LevelId>> started = [];
  int continued = 0;

  /// How many times the navigator disposed it. The fake stays usable, because
  /// a fake variant hands out the same one every time.
  int disposed = 0;

  // The listeners stay, so the same fake can serve a second game.
  @override
  // ignore: must_call_super
  void dispose() => disposed++;
  final List<BoardGesture> played = [];
  int undone = 0;
  int redone = 0;
  int paused = 0;
  int resumed = 0;
  final List<Optional<int>> selected = [];

  /// How the next calls answer. A failure leaves the state as it is.
  AppError? startFailure;
  AppError? continueFailure;
  AppError? playFailure;
  AppError? undoFailure;
  AppError? redoFailure;

  /// When set, [play] or [pause] throws it instead of answering.
  Object? playThrows;
  Object? pauseThrows;

  /// When set, [pause] waits for it before it answers.
  Future<void>? pauseGate;

  /// When set, [play] waits for it before it answers.
  Future<void>? playGate;

  /// When set, [start] and [continueGame] wait for it before they answer.
  Future<void>? startGate;

  /// The state after a successful [play], when the test wants one.
  GameScreenState Function(BoardGesture gesture)? onPlay;

  @override
  GameScreenState get state => _state;

  /// Shows [state] and tells the listeners, like a timer or a move would.
  void emit(GameScreenState state) {
    _state = state;
    notifyListeners();
  }

  Future<Result<GameScreenState, AppError>> _answer(AppError? failure) async =>
      failure == null ? Success(_state) : Failure(failure);

  @override
  Future<Result<GameScreenState, AppError>> start(
    Optional<LevelId> level,
  ) async {
    started.add(level);
    await startGate;
    return _answer(startFailure);
  }

  @override
  Future<Result<GameScreenState, AppError>> continueGame() async {
    continued++;
    await startGate;
    return _answer(continueFailure);
  }

  @override
  Future<Result<GameScreenState, AppError>> play(BoardGesture gesture) async {
    played.add(gesture);
    if (playGate case final gate?) {
      await gate;
    }
    if (playThrows case final thrown?) {
      throw thrown;
    }
    if (playFailure case final failure?) {
      return Failure(failure);
    }
    final next = onPlay;
    if (next != null) {
      emit(next(gesture));
    }
    return Success(_state);
  }

  @override
  Future<Result<GameScreenState, AppError>> undo() {
    undone++;
    return _answer(undoFailure);
  }

  @override
  Future<Result<GameScreenState, AppError>> redo() {
    redone++;
    return _answer(redoFailure);
  }

  @override
  Future<Result<GameScreenState, AppError>> pause() async {
    paused++;
    await pauseGate;
    if (pauseThrows case final thrown?) {
      throw thrown;
    }
    emit(_copyPaused(true));
    return _answer(null);
  }

  @override
  Future<Result<GameScreenState, AppError>> resume() {
    resumed++;
    emit(_copyPaused(false));
    return _answer(null);
  }

  @override
  void selectTrayItem(Optional<int> index) {
    selected.add(index);
  }

  /// What [idleHint] answers.
  IdleHint hint = IdleHint.none;

  @override
  IdleHint idleHint() => hint;

  GameScreenState _copyPaused(bool paused) => buildState(
    gameId: _state.gameId.value,
    levelId: _state.levelId,
    board: _state.board,
    panel: _state.panel,
    selectedTray: _state.selectedTray,
    score: _state.score,
    moves: _state.moves,
    playedTime: _state.playedTime,
    capturedAt: _state.capturedAt,
    timerRunning: _state.timerRunning && !paused,
    paused: paused,
    outcome: _state.outcome,
    canUndo: _state.canUndo,
    canRedo: _state.canRedo,
    showUndo: _state.showUndo,
    showRedo: _state.showRedo,
    message: _state.message,
    result: _state.result,
  );
}

/// A variant of the catalog with the data and answers the test gives it.
class FakeVariant implements IPlayableVariant {
  FakeVariant(
    String id, {
    this.hasLevels = false,
    this.hasUndo = false,
    this.hasRedo = false,
    this.timed = false,
    this.unit = LeaderboardUnit.points,
    IGameViewModel? game,
  }) : gameId = GameId(id),
       _game = game ?? FakeGameViewModel(buildState(gameId: id));

  final GameId gameId;
  final bool hasLevels;
  final bool hasUndo;
  final bool hasRedo;
  final bool timed;
  final LeaderboardUnit unit;
  final IGameViewModel _game;

  /// What [hasSavedGame] answers.
  Result<bool, AppError> saved = const Success(false);

  /// When set, [hasSavedGame] waits for it first.
  Future<void>? savedGate;

  int gamesCreated = 0;

  @override
  VariantDescriptor descriptor() => VariantDescriptor(
    gameId: gameId,
    hasLevels: hasLevels,
    hasUndo: hasUndo,
    hasRedo: hasRedo,
    timed: timed,
    leaderboardUnit: unit,
    maxStars: unit == LeaderboardUnit.stars
        ? const Optional.of(3)
        : const Optional.empty(),
  );

  @override
  Future<Result<bool, AppError>> hasSavedGame() async {
    await savedGate;
    return saved;
  }

  @override
  IGameViewModel createGameViewModel() {
    gamesCreated++;
    return _game;
  }
}

/// A catalog with [variants], in that order.
VariantCatalog catalogOf(List<FakeVariant> variants) {
  final catalog = VariantCatalog();
  variants.forEach(catalog.register);
  return catalog;
}
