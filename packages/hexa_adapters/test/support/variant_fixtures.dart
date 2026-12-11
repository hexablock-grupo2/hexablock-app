import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

/// Everything a test needs to play, save and restore one of the four real
/// variants: its factory, its serializer and a way to find a legal move.
///
/// [candidates] lists the moves worth trying in a state, best first; the
/// test plays the first one the rules accept, so a game is played without
/// the test knowing the rules.
final class VariantFixture<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
> {
  const VariantFixture({
    required this.name,
    required this.factory,
    required this.serializer,
    required this.candidates,
    this.hasUndo = false,
  });

  final String name;
  final GameVariantFactory<TCell, TMove, TState, TPiece> factory;
  final IStateSerializer<TState> serializer;
  final List<TMove> Function(TState state) candidates;
  final bool hasUndo;

  GameId get gameId => factory.gameId();

  /// A new game with a fixed seed.
  GameSession<TCell, TMove, TState> newGame(int seed, DateTime at) =>
      factory.createSession(seed, at);

  /// Plays up to [count] moves on [session] at [at], each one the first
  /// candidate the rules accept, and answers the moves played. It stops
  /// early when the game ends.
  List<TMove> play(
    GameSession<TCell, TMove, TState> session,
    int count,
    DateTime at,
  ) {
    final played = <TMove>[];
    while (played.length < count && !session.result().isPresent) {
      var accepted = false;
      for (final move in candidates(session.current().state)) {
        if (session.play(move, at).isSuccess) {
          played.add(move);
          accepted = true;
          break;
        }
      }
      if (!accepted) {
        break;
      }
    }
    return played;
  }

  /// The state after [moves] moves of a game started with [seed].
  TState stateAfter(int seed, int moves) {
    final at = DateTime.utc(2026, 12, 10);
    final session = newGame(seed, at);
    final played = play(session, moves, at);
    if (played.length != moves) {
      throw StateError('$name: played ${played.length} of $moves moves.');
    }
    return session.current().state;
  }

  /// Plays [moves] on [session] at [at]. Answers whether all were accepted.
  bool replay(
    GameSession<TCell, TMove, TState> session,
    List<TMove> moves,
    DateTime at,
  ) => moves.every((move) => session.play(move, at).isSuccess);
}

/// Gives the same factory for any level, or [failure] when it is set.
final class FixedFactoryProvider<
  TCell extends Object,
  TMove,
  TState extends IGameState<TCell>,
  TPiece extends Object
>
    implements IGameFactoryProvider<TCell, TMove, TState, TPiece> {
  FixedFactoryProvider(this.factory);

  final GameVariantFactory<TCell, TMove, TState, TPiece> factory;
  AppError? failure;

  @override
  Future<Result<GameVariantFactory<TCell, TMove, TState, TPiece>, AppError>>
  factoryFor(Optional<LevelId> level) async {
    if (failure case final error?) {
      return Failure(error);
    }
    return Success(factory);
  }
}

/// The cells of [board] that hold something, by coordinate: what two boards
/// must share to be the same board.
Map<HexCoord, TCell> occupiedCells<TCell extends Object>(
  HexBoard<TCell> board,
) => {
  for (final coord in _cellsOf(board))
    if (board.cellAt(coord) case Present(value: final cell)) coord: cell,
};

/// Every coordinate of [board], in the board's own order.
List<HexCoord> cellsOf<TCell extends Object>(HexBoard<TCell> board) =>
    _cellsOf(board);

List<HexCoord> _cellsOf<TCell extends Object>(HexBoard<TCell> board) {
  final coords = <HexCoord>[];
  final cells = board.cells();
  for (
    var next = cells.next();
    next is Present<HexCoord>;
    next = cells.next()
  ) {
    coords.add(next.value);
  }
  return coords;
}

/// Hexa Lines: every tray piece on every cell where it fits.
VariantFixture<TileColor, PlacePiece, LinesState, ColoredPiece>
linesFixture() => VariantFixture(
  name: 'hexa-lines',
  factory: HexaLinesFactory(),
  serializer: const LinesStateSerializer(),
  candidates: (state) => [
    for (var i = 0; i < state.tray.length; i++)
      for (final anchor in _cellsOf(state.board()))
        if (state.tray[i].shape.placedAt(anchor).every(state.board().isEmptyAt))
          PlacePiece(i, anchor),
  ],
);

/// Hexa Merge: the six slides.
VariantFixture<NumberTile, Slide, MergeState, NumberTile> mergeFixture() =>
    VariantFixture(
      name: 'hexa-merge',
      factory: const HexaMergeFactory(),
      serializer: const MergeStateSerializer(),
      candidates: (state) => [
        for (final direction in HexDirection.values) Slide(direction),
      ],
      hasUndo: true,
    );

/// A Hexa Sort level with a board of 19 cells, three colours and goals that
/// the short games of a test do not reach.
SortLevel sortLevel() =>
    switch (SortLevelBuilder(const LevelId('sort-test'))
        .withRadius(2)
        .withGoals(5)
        .withColors(const [TileColor.red, TileColor.blue, TileColor.green])
        .build()) {
      Success(:final value) => value,
      Failure(:final error) => throw StateError('Bad test level: $error'),
    };

/// Hexa Sort: the stack on every empty cell.
VariantFixture<ColorStack, PlaceStack, SortState, ColorStack> sortFixture() =>
    VariantFixture(
      name: 'hexa-sort',
      factory: HexaSortFactory(sortLevel()),
      serializer: const SortStateSerializer(),
      candidates: (state) => [
        for (final cell in _cellsOf(state.board()))
          if (state.board().isEmptyAt(cell)) PlaceStack(cell),
      ],
    );

/// A Hexa Fit level of seven cells with four pieces (2 + 2 + 2 + 1 cells),
/// small enough to read.
FitLevel fitLevel() => switch (FitLevelBuilder(const LevelId('fit-test'))
    .withFigure(const [
      HexCoord(0, 0),
      HexCoord(1, 0),
      HexCoord(0, 1),
      HexCoord(-1, 1),
      HexCoord(-1, 0),
      HexCoord(0, -1),
      HexCoord(1, -1),
    ])
    .addPiece(const PieceId(1), Piece(const [HexCoord(0, 0), HexCoord(1, 0)]))
    .addPiece(const PieceId(2), Piece(const [HexCoord(0, 0), HexCoord(0, 1)]))
    .addPiece(const PieceId(3), Piece(const [HexCoord(0, 0), HexCoord(1, -1)]))
    .addPiece(const PieceId(4), Piece(const [HexCoord(0, 0)]))
    .withThresholds(
      const StarThresholds(maxMoves: 20, maxTime: Duration(minutes: 5)),
    )
    .build()) {
  Success(:final value) => value,
  Failure(:final error) => throw StateError('Bad test level: $error'),
};

/// Hexa Fit: place pieces 1 to 3 wherever they fit, then turn piece 4 for
/// ever. Piece 4 is never placed, so the figure is never covered and the
/// game never ends by itself. Taking a piece out comes last, so only a test
/// that mixes the moves does it.
VariantFixture<PieceId, FitMove, FitState, FitPiece> fitFixture() =>
    VariantFixture(
      name: 'hexa-fit',
      factory: HexaFitFactory(fitLevel()),
      serializer: const FitStateSerializer(),
      candidates: (state) => [
        for (final piece in state.pieces)
          if (piece.id.value <= 3 && !state.isPlaced(piece.id))
            for (final anchor in _cellsOf(state.board()))
              if (piece.shape.placedAt(anchor).every(state.board().isEmptyAt))
                PlaceFitPiece(piece.id, anchor),
        const RotateFitPiece(PieceId(4), RotationDirection.clockwise),
        for (final piece in state.pieces)
          if (state.isPlaced(piece.id)) RemoveFitPiece(piece.id),
      ],
      hasUndo: true,
    );
