import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

/// The fake cell type of the engine tests: a pebble with a weight.
final class Pebble {
  const Pebble(this.weight);

  final int weight;

  @override
  bool operator ==(Object other) => other is Pebble && other.weight == weight;

  @override
  int get hashCode => weight.hashCode;

  @override
  String toString() => 'Pebble($weight)';
}

/// The fake move: drop the next pebble on a cell.
final class DropPebble {
  const DropPebble(this.at);

  final HexCoord at;
}

/// The fake state: only a board.
final class PebbleState implements IGameState<Pebble> {
  const PebbleState(this._board);

  final HexBoard<Pebble> _board;

  @override
  HexBoard<Pebble> board() => _board;
}

/// Event of the apply step.
final class PebblePlaced extends GameEvent {
  const PebblePlaced(this.at, this.pebble);

  final HexCoord at;
  final Pebble pebble;

  @override
  String name() => 'pebble-placed';
}

/// Event of the resolve step.
final class PebbleSettled extends GameEvent {
  const PebbleSettled();

  @override
  String name() => 'pebble-settled';
}

/// The cells of [board] that hold a pebble, in the board's order.
List<HexCoord> occupiedCells(HexBoard<Pebble> board) {
  final occupied = <HexCoord>[];
  final cells = board.cells();
  for (
    var next = cells.next();
    next is Present<HexCoord>;
    next = cells.next()
  ) {
    if (board.cellAt(next.value).isPresent) {
      occupied.add(next.value);
    }
  }
  return occupied;
}

/// The sum of the weights of every pebble on [board].
int totalWeight(HexBoard<Pebble> board) => occupiedCells(board).fold(
  0,
  (sum, at) =>
      sum +
      switch (board.cellAt(at)) {
        Present(:final value) => value.weight,
        Empty() => 0,
      },
);

/// Rules of the fake game.
///
/// A drop is rejected off the board (`off-board`) or on an occupied cell
/// (`cell-taken`). Applying puts the next piece of the source (a weight 1
/// pebble when the source is empty). The game is won when the board is full
/// and lost as soon as a weight 0 pebble is on it.
final class PebbleRules
    extends GameRulesTemplate<Pebble, DropPebble, PebbleState> {
  PebbleRules(this._shape, this._pieces, {this.onStep, this.resolveAdds});

  static const RejectionReason offBoard = RejectionReason('off-board');
  static const RejectionReason cellTaken = RejectionReason('cell-taken');

  final IBoardShape _shape;
  final IPieceSource<Pebble> _pieces;

  /// Called by every step with its name and the state it receives.
  final void Function(String step, PebbleState state)? onStep;

  /// A pebble the resolve step adds (with a `PebbleSettled` event), when its
  /// cell is empty.
  final ({HexCoord at, Pebble pebble})? resolveAdds;

  @override
  PebbleState initialState() => PebbleState(HexBoard.empty(_shape));

  @protected
  @override
  Result<void, RejectionReason> validate(PebbleState state, DropPebble move) {
    onStep?.call('validate', state);
    if (!_shape.contains(move.at)) {
      return const Failure(offBoard);
    }
    if (!state.board().isEmptyAt(move.at)) {
      return const Failure(cellTaken);
    }
    return const Success(null);
  }

  @protected
  @override
  StateChange<PebbleState> apply(
    PebbleState state,
    DropPebble move,
    Duration elapsed,
  ) {
    onStep?.call('apply', state);
    final pebble = switch (_pieces.next()) {
      Present(:final value) => value,
      Empty() => const Pebble(1),
    };
    return StateChange(PebbleState(state.board().put(move.at, pebble)), [
      PebblePlaced(move.at, pebble),
    ]);
  }

  @protected
  @override
  StateChange<PebbleState> resolve(PebbleState state) {
    onStep?.call('resolve', state);
    final extra = resolveAdds;
    if (extra == null || !state.board().isEmptyAt(extra.at)) {
      return super.resolve(state);
    }
    return StateChange(
      PebbleState(state.board().put(extra.at, extra.pebble)),
      const [PebbleSettled()],
    );
  }

  @protected
  @override
  GameOutcome evaluate(PebbleState state) {
    onStep?.call('evaluate', state);
    final board = state.board();
    final occupied = occupiedCells(board);
    final cursed = occupied.any(
      (at) => switch (board.cellAt(at)) {
        Present(value: Pebble(weight: 0)) => true,
        _ => false,
      },
    );
    if (cursed) {
      return GameOutcome.defeat;
    }
    return occupied.length == _shape.cells.length
        ? GameOutcome.victory
        : GameOutcome.inProgress;
  }
}

/// Scores the weight added to the board by a turn, and remembers what it
/// was given.
final class PebbleScoring implements IScoringPolicy<PebbleState> {
  List<GameEvent> lastEvents = const [];
  PlayStats? lastStats;

  @override
  Score score(
    PebbleState before,
    PebbleState after,
    List<GameEvent> events,
    PlayStats stats,
  ) {
    lastEvents = events;
    lastStats = stats;
    return Score(totalWeight(after.board()) - totalWeight(before.board()));
  }
}

/// Factory of the fake game: a hexagon board of [radius] (7 cells by
/// default).
final class PebbleFactory
    extends GameVariantFactory<Pebble, DropPebble, PebbleState, Pebble> {
  PebbleFactory({
    this.radius = 1,
    VariantCapabilities? capabilities,
    this._starRating = const Optional.empty(),
    this._level = const Optional.empty(),
    this.pieces = const [Pebble(1), Pebble(2), Pebble(3), Pebble(4)],
    this.fixedPieces = false,
  }) : _capabilities = capabilities ?? VariantCapabilities();

  final int radius;

  /// The candidates of a random source, or the pieces in order of a fixed one.
  final List<Pebble> pieces;
  final bool fixedPieces;

  final VariantCapabilities _capabilities;
  final Optional<IStarRating> _starRating;
  final Optional<LevelId> _level;

  /// The scoring of every session built by this factory.
  final PebbleScoring scoring = PebbleScoring();

  /// The generator given to the last piece source: the session's own.
  IRandomSource? lastRandom;

  @override
  GameId gameId() => const GameId('pebbles');

  @override
  Optional<LevelId> levelId() => _level;

  @override
  VariantCapabilities capabilities() => _capabilities;

  @protected
  @override
  IBoardShape createShape() => HexagonShape(radius);

  @protected
  @override
  IPieceSource<Pebble> createPieceSource(IRandomSource random) {
    lastRandom = random;
    return fixedPieces
        ? FixedPieceSource(pieces)
        : RandomPieceSource(pieces, random);
  }

  @protected
  @override
  IGameRules<Pebble, DropPebble, PebbleState> createRules(
    IBoardShape shape,
    IPieceSource<Pebble> pieces,
    IRandomSource random,
  ) => PebbleRules(shape, pieces);

  @protected
  @override
  IScoringPolicy<PebbleState> createScoring() => scoring;

  @protected
  @override
  Optional<IStarRating> createStarRating() => _starRating;
}
