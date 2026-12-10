import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import 'color_stack.dart';
import 'place_stack.dart';
import 'sort_state.dart';
import 'stack_completed.dart';
import 'stack_merged.dart';
import 'stack_placed.dart';

/// The rules of Hexa Sort (§1.3), as the four steps of the turn template:
///
/// - **validate:** the offered stack goes only on an empty cell;
/// - **apply:** the stack is placed (a `stack-placed` event, which scores
///   nothing) and the tray offers a new one;
/// - **resolve:** the cascade. While two neighbouring stacks show the same
///   colour on top, the top chips of one move onto the other. A stack that
///   gathers ten chips of one colour on top loses those ten and meets one
///   goal (R3);
/// - **evaluate:** victory when the level's goals are met; defeat when the
///   board is full, so the next stack has nowhere to go.
///
/// Where the statement is open (R4): each step moves chips towards the
/// stack with the most chips of that colour on top; on a tie, towards the
/// cell that comes first by (q, r). Cells are always checked in the same
/// order, so a cascade always resolves the same way.
final class SortRules
    extends GameRulesTemplate<ColorStack, PlaceStack, SortState> {
  SortRules({
    required this._shape,
    required this._goals,
    required this._stacks,
  });

  /// Why a move is refused: the cell is not on the board.
  static const RejectionReason cellOutsideBoard = RejectionReason(
    'cell-outside-board',
  );

  /// Why a move is refused: the cell already holds a stack.
  static const RejectionReason cellNotEmpty = RejectionReason('cell-not-empty');

  /// Ten chips of one colour complete a stack (§1.3).
  static const int _chipsToComplete = 10;

  final IBoardShape _shape;
  final int _goals;
  final IPieceSource<ColorStack> _stacks;

  /// An empty board, the first offered stack and no goal met yet.
  @override
  SortState initialState() => SortState(
    HexBoard<ColorStack>.empty(_shape),
    next: _draw(),
    goalsDone: 0,
    goalsTarget: _goals,
  );

  @override
  @protected
  Result<void, RejectionReason> validate(SortState state, PlaceStack move) {
    if (!_shape.contains(move.at)) {
      return const Failure(cellOutsideBoard);
    }
    return state.board().isEmptyAt(move.at)
        ? const Success(null)
        : const Failure(cellNotEmpty);
  }

  @override
  @protected
  StateChange<SortState> apply(
    SortState state,
    PlaceStack move,
    Duration elapsed,
  ) => StateChange(
    SortState(
      state.board().put(move.at, state.next),
      next: _draw(),
      goalsDone: state.goalsDone,
      goalsTarget: state.goalsTarget,
    ),
    [StackPlaced(move.at)],
  );

  /// The cascade. It always ends: every transfer joins two runs of one
  /// colour into one, so the number of runs on the board goes down each
  /// time.
  @override
  @protected
  StateChange<SortState> resolve(SortState state) {
    var board = state.board();
    var goalsDone = state.goalsDone;
    final events = <GameEvent>[];

    for (
      var transfer = _nextTransfer(board);
      transfer is Present<_Transfer>;
      transfer = _nextTransfer(board)
    ) {
      final from = transfer.value.from;
      final giver = transfer.value.giver;
      final into = transfer.value.into;
      final receiver = transfer.value.receiver;
      final color = giver.topColor();
      final count = giver.topRun();
      events.add(StackMerged(from, into, color, count));
      board = _putOrClear(board, from, giver.withoutTop(count));

      Optional<ColorStack> received = Optional.of(
        receiver.withOnTop(color, count),
      );
      while (received is Present<ColorStack> &&
          received.value.topRun() >= _chipsToComplete) {
        received = received.value.withoutTop(_chipsToComplete);
        goalsDone++;
        events.add(StackCompleted(into, color));
      }
      board = _putOrClear(board, into, received);
    }

    return StateChange(
      SortState(
        board,
        next: state.next,
        goalsDone: goalsDone,
        goalsTarget: state.goalsTarget,
      ),
      events,
    );
  }

  @override
  @protected
  GameOutcome evaluate(SortState state) {
    if (state.goalsDone >= state.goalsTarget) {
      return GameOutcome.victory;
    }
    // Lost when the board is full: the walk stops at the first empty cell.
    final board = state.board();
    final cells = board.cells();
    for (
      var next = cells.next();
      next is Present<HexCoord>;
      next = cells.next()
    ) {
      if (board.isEmptyAt(next.value)) {
        return GameOutcome.inProgress;
      }
    }
    return GameOutcome.defeat;
  }

  /// The next stack of the tray. Hexa Sort's source never runs out, so an
  /// empty one is a programming error.
  ColorStack _draw() => switch (_stacks.next()) {
    Present(:final value) => value,
    Empty() => throw StateError(
      'The stack source ran out: Hexa Sort needs one that never does',
    ),
  };

  /// The next transfer of the cascade, or empty when the board is stable.
  ///
  /// Among all pairs of neighbouring stacks with the same colour on top,
  /// it picks the one whose receiver ends up with the longest run of that
  /// colour, so chips always go towards the stack that has the most (§1.3).
  /// Inside a pair, the receiver is the stack with the longer run; on a tie,
  /// the cell that comes first by (q, r). Cells are checked by (q, r) and
  /// neighbours clockwise from the east, and the first best pair wins, so
  /// the same board always resolves the same way.
  static Optional<_Transfer> _nextTransfer(HexBoard<ColorStack> board) {
    Optional<_Transfer> best = const Optional.empty();
    var bestRun = 0;
    final cells = board.cells();
    for (var c = cells.next(); c is Present<HexCoord>; c = cells.next()) {
      final cell = c.value;
      if (board.cellAt(cell) case Present(value: final first)) {
        final neighbors = board.neighborsOf(cell);
        for (
          var n = neighbors.next();
          n is Present<HexCoord>;
          n = neighbors.next()
        ) {
          final other = n.value;
          if (board.cellAt(other) case Present(value: final second)
              when second.topColor() == first.topColor()) {
            final transfer = second.topRun() > first.topRun()
                ? _Transfer(cell, first, other, second)
                : _Transfer(other, second, cell, first);
            final run = transfer.receiver.topRun();
            if (run > bestRun) {
              best = Optional.of(transfer);
              bestRun = run;
            }
          }
        }
      }
    }
    return best;
  }

  static HexBoard<ColorStack> _putOrClear(
    HexBoard<ColorStack> board,
    HexCoord at,
    Optional<ColorStack> stack,
  ) => switch (stack) {
    Present(:final value) => board.put(at, value),
    Empty() => board.clear(at),
  };
}

/// One move of chips in the cascade: from the giver's cell onto the
/// receiver's.
final class _Transfer {
  const _Transfer(this.from, this.giver, this.into, this.receiver);

  final HexCoord from;
  final ColorStack giver;
  final HexCoord into;
  final ColorStack receiver;
}
