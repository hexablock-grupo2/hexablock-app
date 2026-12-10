import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

// Two tiny fake variants with different cell, move, state and piece types.
// The use cases of this package are generic, so they are tested with these
// instead of with the real variants (which this layer must not import).

/// Cell of the Pebble variant.
final class Pebble {
  const Pebble();
}

/// State of the Pebble variant: the board and how many pebbles were put.
final class PebbleState implements IGameState<Pebble> {
  const PebbleState(this._board, this.placed);

  final HexBoard<Pebble> _board;
  final int placed;

  @override
  HexBoard<Pebble> board() => _board;
}

/// The only move of Pebble: put a pebble on [at].
final class PebbleMove {
  const PebbleMove(this.at);

  final HexCoord at;
}

/// A pebble was put on the board.
final class PebblePlaced extends GameEvent {
  const PebblePlaced();

  @override
  String name() => 'pebble-placed';
}

/// Rules of Pebble: a pebble goes on a free cell of a 7-cell board, and the
/// game ends with [outcomeAtGoal] when [goal] pebbles are on it.
final class PebbleRules
    extends GameRulesTemplate<Pebble, PebbleMove, PebbleState> {
  PebbleRules(this._shape, this._goal, this._outcomeAtGoal);

  static const RejectionReason outsideBoard = RejectionReason('outside-board');
  static const RejectionReason cellTaken = RejectionReason('cell-taken');

  final IBoardShape _shape;
  final int _goal;
  final GameOutcome _outcomeAtGoal;

  @override
  PebbleState initialState() => PebbleState(HexBoard<Pebble>.empty(_shape), 0);

  @override
  @protected
  Result<void, RejectionReason> validate(PebbleState state, PebbleMove move) {
    if (!_shape.contains(move.at)) {
      return const Failure(outsideBoard);
    }
    return state.board().isEmptyAt(move.at)
        ? const Success(null)
        : const Failure(cellTaken);
  }

  @override
  @protected
  StateChange<PebbleState> apply(
    PebbleState state,
    PebbleMove move,
    Duration elapsed,
  ) => StateChange(
    PebbleState(state.board().put(move.at, const Pebble()), state.placed + 1),
    const [PebblePlaced()],
  );

  @override
  @protected
  GameOutcome evaluate(PebbleState state) =>
      state.placed >= _goal ? _outcomeAtGoal : GameOutcome.inProgress;
}

/// Ten points for every turn.
final class PebbleScoring implements IScoringPolicy<PebbleState> {
  const PebbleScoring();

  @override
  Score score(
    PebbleState before,
    PebbleState after,
    List<GameEvent> events,
    PlayStats stats,
  ) => const Score(10);
}

/// Builds Pebble games. Undo, redo, stopwatch and stars are switches, so one
/// fake covers the capabilities a use case may meet.
final class PebbleFactory
    extends GameVariantFactory<Pebble, PebbleMove, PebbleState, int> {
  const PebbleFactory({
    this.goal = 3,
    this.outcomeAtGoal = GameOutcome.victory,
    this.level = const Optional.empty(),
    this.undoUses = 0,
    this.redo = false,
    this.timed = false,
    this.stars = false,
  });

  static const GameId id = GameId('pebble');

  /// How many pebbles end the game.
  final int goal;
  final GameOutcome outcomeAtGoal;
  final Optional<LevelId> level;

  /// How many undos a game allows; 0 means the variant has no undo.
  final int undoUses;
  final bool redo;
  final bool timed;

  /// Whether the variant awards stars (one per 10 points, up to three).
  final bool stars;

  @override
  GameId gameId() => id;

  @override
  Optional<LevelId> levelId() => level;

  @override
  VariantCapabilities capabilities() => VariantCapabilities(
    undo: undoUses == 0
        ? const Optional.empty()
        : Optional.of(LimitedUndo(moves: 5, uses: undoUses)),
    redo: redo,
    timed: timed,
  );

  @override
  @protected
  HexagonShape createShape() => HexagonShape(1);

  @override
  @protected
  FixedPieceSource<int> createPieceSource(IRandomSource random) =>
      FixedPieceSource(const <int>[]);

  @override
  @protected
  PebbleRules createRules(
    IBoardShape shape,
    IPieceSource<int> pieces,
    IRandomSource random,
  ) => PebbleRules(shape, goal, outcomeAtGoal);

  @override
  @protected
  PebbleScoring createScoring() => const PebbleScoring();

  @override
  @protected
  Optional<IStarRating> createStarRating() => stars
      ? const Optional.of(ScoreStarRating([Score(10), Score(20), Score(30)]))
      : const Optional.empty();
}

/// Cell of the Drop variant, a type unrelated to [Pebble].
final class Drop {
  const Drop(this.size);

  final int size;
}

/// State of the Drop variant.
final class DropState implements IGameState<Drop> {
  const DropState(this._board);

  final HexBoard<Drop> _board;

  @override
  HexBoard<Drop> board() => _board;
}

/// The only move of Drop: let a drop fall on [at].
final class DropMove {
  const DropMove(this.at);

  final HexCoord at;
}

/// Rules of Drop: any free cell takes a drop; two drops win.
final class DropRules extends GameRulesTemplate<Drop, DropMove, DropState> {
  DropRules(this._shape);

  static const RejectionReason cellTaken = RejectionReason('cell-taken');

  final IBoardShape _shape;

  @override
  DropState initialState() => DropState(HexBoard<Drop>.empty(_shape));

  @override
  @protected
  Result<void, RejectionReason> validate(DropState state, DropMove move) =>
      state.board().isEmptyAt(move.at)
      ? const Success(null)
      : const Failure(cellTaken);

  @override
  @protected
  StateChange<DropState> apply(
    DropState state,
    DropMove move,
    Duration elapsed,
  ) => StateChange(DropState(state.board().put(move.at, const Drop(1))));

  @override
  @protected
  GameOutcome evaluate(DropState state) {
    var drops = 0;
    final cells = state.board().cells();
    for (
      var next = cells.next();
      next is Present<HexCoord>;
      next = cells.next()
    ) {
      if (!state.board().isEmptyAt(next.value)) {
        drops++;
      }
    }
    return drops >= 2 ? GameOutcome.victory : GameOutcome.inProgress;
  }
}

/// Five points for every turn.
final class DropScoring implements IScoringPolicy<DropState> {
  const DropScoring();

  @override
  Score score(
    DropState before,
    DropState after,
    List<GameEvent> events,
    PlayStats stats,
  ) => const Score(5);
}

/// Builds Drop games: no undo, no redo, no stopwatch.
final class DropFactory
    extends GameVariantFactory<Drop, DropMove, DropState, String> {
  const DropFactory();

  static const GameId id = GameId('drop');

  @override
  GameId gameId() => id;

  @override
  Optional<LevelId> levelId() => const Optional.empty();

  @override
  VariantCapabilities capabilities() => VariantCapabilities();

  @override
  @protected
  HexagonShape createShape() => HexagonShape(1);

  @override
  @protected
  FixedPieceSource<String> createPieceSource(IRandomSource random) =>
      FixedPieceSource(const <String>[]);

  @override
  @protected
  DropRules createRules(
    IBoardShape shape,
    IPieceSource<String> pieces,
    IRandomSource random,
  ) => DropRules(shape);

  @override
  @protected
  DropScoring createScoring() => const DropScoring();
}
