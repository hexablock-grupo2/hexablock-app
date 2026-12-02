// FAKE: a pretend game so the generic game screen can be built and tested
// before the engine exists. Same made-up rules for every variant:
// - tapping an empty cell fills it with the selected tray item (+10 points);
// - tapping a filled cell empties it;
// - swiping fills the first empty cell with a "2" (+4 points);
// - filling the whole board wins; reaching the move limit first loses.
// It has no timer and no saved game. Replace with the real GameViewModel over
// the generic use cases.

import '../board_view.dart';
import '../common/app_error.dart';
import '../common/result.dart';
import '../game/game_screen_state.dart';
import '../game/game_view_model.dart';
import '../observable_view_model.dart';
import '../result/game_result_view.dart';
import 'fake_game_setups.dart';
import 'fake_level_catalog.dart';

final class _Snapshot {
  const _Snapshot(this.cells, this.score, this.moves);

  final Map<(int, int), CellView> cells;
  final int score;
  final int moves;
}

class FakeGameViewModel extends ObservableViewModel implements IGameViewModel {
  FakeGameViewModel({required this.variantId, required this.setup}) {
    _reset(null);
  }

  /// Uses the setup registered for [variantId] in [fakeGameSetups].
  factory FakeGameViewModel.forVariant(String variantId) {
    final setup = fakeGameSetups[variantId];
    if (setup == null) {
      throw ArgumentError.value(variantId, 'variantId', 'No fake setup');
    }
    return FakeGameViewModel(variantId: variantId, setup: setup);
  }

  static const int bestScore = 8192;

  final String variantId;
  final FakeGameSetup setup;

  String? _levelId;
  late _Snapshot _current;
  final List<_Snapshot> _undone = [];
  final List<_Snapshot> _history = [];
  int _selected = 0;
  bool _paused = false;
  GameMessage? _message;
  GameOutcomeView _outcome = GameOutcomeView.inProgress;
  late GameScreenState _state;

  @override
  GameScreenState get state => _state;

  @override
  Future<Result<GameScreenState, AppError>> start(String? levelId) async {
    _reset(levelId);
    return Success(_state);
  }

  @override
  Future<Result<GameScreenState, AppError>> continueGame() async =>
      const Failure(
        AppError(GameErrorCodes.noSavedGame, 'The fake game saves nothing'),
      );

  @override
  Future<Result<GameScreenState, AppError>> play(BoardGesture gesture) async {
    if (_paused || !_inProgress) return _rejected('Game paused or finished');
    switch (gesture) {
      case SelectTrayItem(:final index):
        if (index < 0 || index >= setup.tray.length) {
          return _rejected('No tray item $index');
        }
        _selected = index;
        _refresh();
      case TapCell(:final q, :final r):
        if (!_tap(q, r)) return _rejected('No cell ($q, $r)');
      case Swipe():
        if (!_swipe()) return _rejected('No empty cell to fill');
    }
    return Success(_state);
  }

  @override
  Future<Result<GameScreenState, AppError>> undo() async {
    if (!_canUndo) {
      return const Failure(
        AppError(GameErrorCodes.nothingToUndo, 'Nothing to undo'),
      );
    }
    if (setup.redo) _undone.add(_current);
    _current = _history.removeLast();
    _message = null;
    _evaluate();
    _refresh();
    return Success(_state);
  }

  @override
  Future<Result<GameScreenState, AppError>> redo() async {
    if (!_canRedo) {
      return const Failure(
        AppError(GameErrorCodes.nothingToRedo, 'Nothing to redo'),
      );
    }
    _history.add(_current);
    _current = _undone.removeLast();
    _evaluate();
    _refresh();
    return Success(_state);
  }

  @override
  Future<Result<GameScreenState, AppError>> pause() async {
    _paused = true;
    _refresh();
    return Success(_state);
  }

  @override
  Future<Result<GameScreenState, AppError>> resume() async {
    _paused = false;
    _refresh();
    return Success(_state);
  }

  Result<GameScreenState, AppError> _rejected(String message) =>
      Failure(AppError(GameErrorCodes.moveRejected, message));

  bool _tap(int q, int r) {
    final cell = _current.cells[(q, r)];
    if (cell == null) return false;
    final next = Map.of(_current.cells);
    if (_isEmpty(cell)) {
      // Nothing to place when the variant has no tray (Hexa Merge).
      if (setup.tray.isEmpty) return false;
      final piece = setup.tray[_selected].cells.first;
      next[(q, r)] = CellView(
        q: q,
        r: r,
        color: piece.color,
        label: piece.label,
        layers: piece.layers,
      );
      _commit(
        next,
        10,
        const GameMessage(GameMessageKind.pointsGained, amount: 10),
      );
    } else {
      next[(q, r)] = CellView(q: q, r: r);
      _commit(next, 0, null);
    }
    return true;
  }

  bool _swipe() {
    final empty = _current.cells.values.where(_isEmpty).firstOrNull;
    if (empty == null) return false;
    final next = Map.of(_current.cells);
    next[(empty.q, empty.r)] = CellView(
      q: empty.q,
      r: empty.r,
      color: 'yellow',
      label: '2',
    );
    _commit(
      next,
      4,
      const GameMessage(GameMessageKind.merged, detail: '2 + 2 = 4'),
    );
    return true;
  }

  void _commit(
    Map<(int, int), CellView> cells,
    int points,
    GameMessage? message,
  ) {
    final limit = setup.undoLimit;
    if (limit != null) {
      _history.add(_current);
      if (limit > 0 && _history.length > limit) _history.removeAt(0);
    }
    _undone.clear();
    _current = _Snapshot(
      Map.unmodifiable(cells),
      _current.score + points,
      _current.moves + 1,
    );
    _message = message;
    _evaluate();
    _refresh();
  }

  void _evaluate() {
    if (!_current.cells.values.any(_isEmpty)) {
      _outcome = GameOutcomeView.victory;
    } else if (_current.moves >= setup.moveLimit) {
      _outcome = GameOutcomeView.defeat;
    } else {
      _outcome = GameOutcomeView.inProgress;
    }
  }

  bool get _inProgress => _outcome == GameOutcomeView.inProgress;
  bool get _canUndo =>
      setup.hasUndo && _history.isNotEmpty && !_paused && _inProgress;
  bool get _canRedo =>
      setup.redo && _undone.isNotEmpty && !_paused && _inProgress;

  static bool _isEmpty(CellView cell) =>
      cell.color == null && cell.label == null && cell.layers.isEmpty;

  void _reset(String? levelId) {
    _levelId = levelId;
    _current = _Snapshot(
      Map.unmodifiable({
        for (final cell in setup.board.cells) (cell.q, cell.r): cell,
      }),
      0,
      0,
    );
    _history.clear();
    _undone.clear();
    _selected = 0;
    _paused = false;
    _message = null;
    _outcome = GameOutcomeView.inProgress;
    _refresh();
  }

  /// Rebuilds [state]. Player actions return it; they do not notify.
  void _refresh() {
    _state = GameScreenState(
      board: BoardView(List.unmodifiable(_current.cells.values)),
      hud: [for (final kind in setup.hud) _stat(kind)],
      tray: [
        for (var i = 0; i < setup.tray.length; i++)
          TrayItemView(shape: setup.tray[i], selected: i == _selected),
      ],
      trayKind: setup.trayKind,
      score: _current.score,
      moves: _current.moves,
      message: _message,
      showUndo: setup.hasUndo,
      showRedo: setup.redo,
      canUndo: _canUndo,
      canRedo: _canRedo,
      paused: _paused,
      outcome: _outcome,
      result: _inProgress ? null : _result(),
    );
  }

  HudStat _stat(HudStatKind kind) {
    final cells = _current.cells.values;
    return switch (kind) {
      HudStatKind.score => HudStat(kind, _current.score),
      HudStatKind.best => HudStat(
        kind,
        _current.score > bestScore ? _current.score : bestScore,
      ),
      HudStatKind.level => HudStat(kind, _levelNumber ?? 1),
      HudStatKind.pieces => HudStat(
        kind,
        cells.where((c) => !_isEmpty(c)).length,
        total: cells.length,
      ),
      HudStatKind.goals => HudStat(kind, _current.score ~/ 50, total: 6),
      HudStatKind.moves => HudStat(
        kind,
        _current.moves,
        total: setup.moveLimit,
      ),
    };
  }

  int? get _levelNumber {
    final id = _levelId;
    return id == null ? null : int.tryParse(id.split('-').last);
  }

  GameResultView _result() {
    final victory = _outcome == GameOutcomeView.victory;
    final number = _levelNumber;
    return GameResultView(
      variantId: variantId,
      levelId: _levelId,
      victory: victory,
      score: _current.score,
      stars: _levelId == null ? null : (victory ? _stars() : 0),
      nextLevelId: number != null && number < setup.levelCount
          ? FakeLevelCatalog.levelIdOf(variantId, number + 1)
          : null,
    );
  }

  int _stars() {
    final ratio = _current.moves / setup.moveLimit;
    if (ratio <= 0.5) return 3;
    if (ratio <= 0.75) return 2;
    return 1;
  }
}
