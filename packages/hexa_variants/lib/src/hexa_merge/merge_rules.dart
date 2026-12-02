import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import 'merge_state.dart';
import 'number_tile.dart';
import 'slide.dart';
import 'tile_merged.dart';
import 'tile_spawned.dart';

/// The rules of Hexa Merge (§1.4), as the four steps of the turn template:
///
/// - **validate:** a slide is allowed only if it changes the board;
/// - **apply:** every tile slides to the edge and equal tiles merge;
/// - **resolve:** a new tile (2 or 4) appears on a random empty cell;
/// - **evaluate:** the game is lost when no slide changes the board. It is
///   endless: there is no victory (C30, a question for the professor).
final class MergeRules
    extends GameRulesTemplate<NumberTile, Slide, MergeState> {
  MergeRules({
    required this._shape,
    required this._spawns,
    required this._random,
    this._slider = const MergeSlider(),
  });

  /// Why a slide is refused: nothing would move.
  static const RejectionReason nothingMoves = RejectionReason('nothing-moves');

  /// As in 2048, a game starts with two tiles.
  static const int _initialTiles = 2;

  final BoardShape _shape;
  final IPieceSource<NumberTile> _spawns;
  final IRandomSource _random;
  final MergeSlider<NumberTile> _slider;

  /// An empty board with two new tiles on random cells.
  @override
  MergeState initialState() {
    var board = HexBoard<NumberTile>.empty(_shape);
    for (var i = 0; i < _initialTiles; i++) {
      board = _spawn(board).board;
    }
    return MergeState(board);
  }

  @override
  @protected
  Result<void, RejectionReason> validate(MergeState state, Slide move) =>
      _slider.slide(state.board(), move.direction).changed
      ? const Success(null)
      : const Failure(nothingMoves);

  @override
  @protected
  StateChange<MergeState> apply(
    MergeState state,
    Slide move,
    Duration elapsed,
  ) {
    final outcome = _slider.slide(state.board(), move.direction);
    return StateChange(MergeState(outcome.board), [
      for (final merge in outcome.merges)
        TileMerged(merge.at, merge.cell.value),
    ]);
  }

  @override
  @protected
  StateChange<MergeState> resolve(MergeState state) {
    final spawned = _spawn(state.board());
    return StateChange(MergeState(spawned.board), spawned.events);
  }

  @override
  @protected
  GameOutcome evaluate(MergeState state) =>
      HexDirection.values.any(
        (direction) => _slider.slide(state.board(), direction).changed,
      )
      ? GameOutcome.inProgress
      : GameOutcome.defeat;

  /// Puts the next tile on a random empty cell. The empty cells are always
  /// taken in the same order (the board's lines along `q`), so the same
  /// random numbers always give the same board.
  ({HexBoard<NumberTile> board, List<GameEvent> events}) _spawn(
    HexBoard<NumberTile> board,
  ) {
    final empty = _emptyCells(board);
    if (empty.isEmpty) {
      return (board: board, events: const []);
    }
    switch (_spawns.next()) {
      case Empty():
        return (board: board, events: const []);
      case Present(value: final tile):
        final at = empty[_random.nextInt(empty.length)];
        return (
          board: board.put(at, tile),
          events: [TileSpawned(at, tile.value)],
        );
    }
  }

  static List<HexCoord> _emptyCells(HexBoard<NumberTile> board) {
    final empty = <HexCoord>[];
    final lines = board.linesAlong(HexAxis.q);
    for (
      var next = lines.next();
      next is Present<HexLine>;
      next = lines.next()
    ) {
      empty.addAll(next.value.cells.where(board.isEmptyAt));
    }
    return empty;
  }
}
