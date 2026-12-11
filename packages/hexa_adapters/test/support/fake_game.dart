import 'dart:async';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'fake_cell.dart';
import 'scripted_command.dart';

const fakeGameId = GameId('fake-game');

/// A move of the fake game: aim at the cell (q, r), with the tray item
/// [fromTray] when it comes from the tray, or turn that tray item when
/// [clockwise] is set. It has no rules: the use cases are scripted.
final class FakeMove {
  const FakeMove(this.q, this.r, {this.fromTray, this.clockwise});

  final int q;
  final int r;
  final int? fromTray;
  final bool? clockwise;

  @override
  bool operator ==(Object other) =>
      other is FakeMove &&
      other.q == q &&
      other.r == r &&
      other.fromTray == fromTray &&
      other.clockwise == clockwise;

  @override
  int get hashCode => Object.hash(q, r, fromTray, clockwise);
}

/// The state of the fake game: a board and how many pieces the tray holds.
/// The points live in the snapshot, not here.
final class FakeState implements IGameState<FakeCell> {
  FakeState({this.trayCount = 0, HexBoard<FakeCell>? board})
    : _board = board ?? HexBoard<FakeCell>.empty(HexagonShape(1));

  final int trayCount;
  final HexBoard<FakeCell> _board;

  @override
  HexBoard<FakeCell> board() => _board;
}

final class FakeCellMapper implements ICellViewMapper<FakeCell> {
  @override
  bool get cellsCanStack => false;

  @override
  CellView toCellView(HexCoord at, FakeCell cell) =>
      CellView(q: at.q, r: at.r, color: Optional.of(cell.name));
}

/// Turns a tap into a move, a tray drop into a tray move, a turn into a turn
/// move, and ignores the rest.
final class FakeGestureMapper
    implements IGestureToMoveMapper<FakeMove, FakeState> {
  @override
  Optional<FakeMove> toMove(BoardGesture gesture, FakeState state) =>
      switch (gesture) {
        TapCell(:final q, :final r) => Optional.of(FakeMove(q, r)),
        PlaceTrayItem(:final trayIndex, :final q, :final r) => Optional.of(
          FakeMove(q, r, fromTray: trayIndex),
        ),
        RotateTrayItem(:final trayIndex, :final clockwise) => Optional.of(
          FakeMove(0, 0, fromTray: trayIndex, clockwise: clockwise),
        ),
        _ => const Optional.empty(),
      };
}

/// Shows a tray of items that all look like [shape].
final class FakePanelMapper implements IGamePanelMapper<FakeState> {
  FakePanelMapper({this.shape = BoardView.empty});

  final BoardView shape;

  @override
  PanelView toPanel(FakeState state, Optional<int> selectedTray) => PanelView(
    tray: TrayView('tray.pieces', [
      for (var i = 0; i < state.trayCount; i++)
        TrayItemView(shape: shape, selected: selectedTray == Optional.of(i)),
    ]),
    stats: const [],
  );
}

VariantDescriptor fakeDescriptor({
  bool hasUndo = true,
  bool hasRedo = true,
  bool timed = false,
  GameId gameId = fakeGameId,
}) => VariantDescriptor(
  gameId: gameId,
  hasLevels: false,
  hasUndo: hasUndo,
  hasRedo: hasRedo,
  timed: timed,
  leaderboardUnit: LeaderboardUnit.points,
  maxStars: const Optional.empty(),
);

/// What a use case answers for the fake game.
ActiveGameResponse<FakeState> fakeResponse({
  int points = 0,
  int moves = 0,
  int trayCount = 0,
  GameOutcome outcome = GameOutcome.inProgress,
  bool paused = false,
  Optional<Duration> playedTime = const Optional.empty(),
  bool canUndo = false,
  bool canRedo = false,
  Optional<GameResult> result = const Optional.empty(),
  Optional<LevelId> levelId = const Optional.empty(),
  List<GameEvent> events = const [],
}) => ActiveGameResponse(
  levelId: levelId,
  snapshot: GameSnapshot(
    state: FakeState(
      trayCount: trayCount,
      board: HexBoard<FakeCell>.empty(HexagonShape(1))
          .put(HexCoord.origin, const FakeCell('x')),
    ),
    score: Score(points),
    outcome: outcome,
    moves: moves,
    undos: 0,
  ),
  paused: paused,
  playedTime: playedTime,
  canUndo: canUndo,
  canRedo: canRedo,
  result: result,
  events: events,
);

/// Something that happened in a turn of the fake game.
final class FakeEvent extends GameEvent {
  const FakeEvent();

  @override
  String name() => 'fake-event';
}

/// Animates every turn of the fake game the same way, and remembers the turns
/// it was asked about.
final class FakeTurnAnimations implements ITurnAnimationMapper<FakeState> {
  final List<({FakeState before, List<GameEvent> events, FakeState after})>
  turns = [];

  @override
  TurnAnimation toAnimation(
    FakeState before,
    List<GameEvent> events,
    FakeState after,
  ) {
    turns.add((before: before, events: events, after: after));
    return TurnAnimation(length: Duration(milliseconds: 100 * turns.length));
  }

  @override
  Set<String> sounds() => const {};
}

/// Answers every check with [allows], and remembers the moves of each one.
final class FakeMoveCheck
    implements IQueryService<CheckMoves<FakeMove>, List<bool>> {
  FakeMoveCheck(this.allows);

  final bool Function(FakeMove move) allows;
  final List<List<FakeMove>> checks = [];

  @override
  Future<Result<List<bool>, AppError>> execute(
    CheckMoves<FakeMove> query,
  ) async {
    checks.add(query.moves);
    return Success([for (final move in query.moves) allows(move)]);
  }
}

/// A use case that answers when the test says so, to hold an action in
/// flight.
final class GatedCommand<TIn, TOut>
    implements ICommandService<TIn, TOut>, IQueryService<TIn, TOut> {
  final Completer<Result<TOut, AppError>> _gate = Completer();

  int calls = 0;

  void release(Result<TOut, AppError> answer) => _gate.complete(answer);

  /// Makes the held call throw [error].
  void releaseWithError(Object error) => _gate.completeError(error);

  @override
  Future<Result<TOut, AppError>> execute(TIn request) {
    calls++;
    return _gate.future;
  }
}

/// A use case that holds every call until the test answers it, in any
/// order, to make answers arrive out of order.
final class OutOfOrderQuery<TIn, TOut>
    implements ICommandService<TIn, TOut>, IQueryService<TIn, TOut> {
  final List<Completer<Result<TOut, AppError>>> _calls = [];

  /// Every request received, in order.
  final List<TIn> requests = [];

  /// Answers the call number [index] (from 0).
  void answer(int index, Result<TOut, AppError> answer) =>
      _calls[index].complete(answer);

  @override
  Future<Result<TOut, AppError>> execute(TIn request) {
    requests.add(request);
    final call = Completer<Result<TOut, AppError>>();
    _calls.add(call);
    return call.future;
  }
}

typedef FakeResponse = ActiveGameResponse<FakeState>;

/// The use cases of the fake game, each one a scripted answer.
final class FakeGame {
  FakeGame({
    ScriptedCommand<StartGame, FakeResponse>? start,
    ScriptedCommand<ApplyMove<FakeMove>, FakeResponse>? applyMove,
    ScriptedCommand<UndoMove, FakeResponse>? undo,
    ScriptedCommand<RedoMove, FakeResponse>? redo,
    ScriptedCommand<SetPaused, FakeResponse>? setPaused,
    ScriptedCommand<GetActiveGame, Optional<FakeResponse>>? getActive,
  }) : start = start ?? _answering(fakeResponse()),
       applyMove = applyMove ?? _answering(fakeResponse()),
       undo = undo ?? _answering(fakeResponse()),
       redo = redo ?? _answering(fakeResponse()),
       setPaused = setPaused ?? _answering(fakeResponse()),
       getActive =
           getActive ??
           ScriptedCommand.answering(const Success(Optional.empty()));

  final ScriptedCommand<StartGame, FakeResponse> start;
  final ScriptedCommand<ApplyMove<FakeMove>, FakeResponse> applyMove;
  final ScriptedCommand<UndoMove, FakeResponse> undo;
  final ScriptedCommand<RedoMove, FakeResponse> redo;
  final ScriptedCommand<SetPaused, FakeResponse> setPaused;
  final ScriptedCommand<GetActiveGame, Optional<FakeResponse>> getActive;

  /// The use cases, with [movesBy] and [pausesBy] in place of the scripted
  /// move and pause commands when given. Without [checksBy], every move is
  /// allowed.
  GameUseCases<FakeMove, FakeState> useCases({
    ICommandService<ApplyMove<FakeMove>, FakeResponse>? movesBy,
    ICommandService<SetPaused, FakeResponse>? pausesBy,
    IQueryService<CheckMoves<FakeMove>, List<bool>>? checksBy,
  }) => GameUseCases(
    start: start,
    applyMove: movesBy ?? applyMove,
    undo: undo,
    redo: redo,
    setPaused: pausesBy ?? setPaused,
    getActive: getActive,
    checkMoves: checksBy ?? FakeMoveCheck((_) => true),
  );

  static ScriptedCommand<TIn, FakeResponse> _answering<TIn>(
    FakeResponse response,
  ) => ScriptedCommand.answering(Success(response));
}
