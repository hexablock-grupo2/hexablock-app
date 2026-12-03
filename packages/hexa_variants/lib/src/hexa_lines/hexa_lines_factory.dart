import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import '../shared/tile_color.dart';
import 'colored_piece.dart';
import 'lines_rules.dart';
import 'lines_scoring.dart';
import 'lines_state.dart';
import 'place_piece.dart';

/// Builds the Hexa Lines family (Abstract Factory): a hexagon of radius 4,
/// random pieces from a catalog in every colour, the Lines rules and the
/// Lines scoring.
///
/// Board size, piece shapes and scoring are configuration: another size,
/// another piece shape or another scoring policy needs no new rule (§3.1).
final class HexaLinesFactory
    extends
        GameVariantFactory<TileColor, PlacePiece, LinesState, ColoredPiece> {
  HexaLinesFactory({
    this._radius = 4,
    Optional<List<Piece>> catalog = const Optional.empty(),
    this._scoring = const LinesScoring(),
  }) : _catalog = switch (catalog) {
         Present(:final value) => List.unmodifiable(value),
         Empty() => standardCatalog(),
       };

  static const GameId id = GameId('hexa-lines');

  final int _radius;
  final List<Piece> _catalog;
  final IScoringPolicy<LinesState> _scoring;

  /// The default piece shapes: poly-hexagons of 1 to 5 cells (§1.1). Lines
  /// of 2 to 5 cells come along each of the three axes; then two small
  /// triangles and a rhombus.
  static List<Piece> standardCatalog() {
    Piece line(HexDirection direction, int length) => Piece([
      for (var i = 0; i < length; i++)
        HexCoord(direction.offset.q * i, direction.offset.r * i),
    ]);
    const axes = [
      HexDirection.east,
      HexDirection.southEast,
      HexDirection.southWest,
    ];
    return List.unmodifiable([
      Piece(const [HexCoord.origin]),
      for (var length = 2; length <= 5; length++)
        for (final axis in axes) line(axis, length),
      Piece(const [HexCoord.origin, HexCoord(1, 0), HexCoord(0, 1)]),
      Piece(const [HexCoord.origin, HexCoord(1, 0), HexCoord(1, -1)]),
      Piece(const [
        HexCoord.origin,
        HexCoord(1, 0),
        HexCoord(0, 1),
        HexCoord(1, 1),
      ]),
    ]);
  }

  @override
  GameId gameId() => id;

  /// Hexa Lines has no levels.
  @override
  Optional<LevelId> levelId() => const Optional.empty();

  /// No undo, no redo and no stopwatch (§1.5).
  @override
  VariantCapabilities capabilities() => VariantCapabilities();

  @override
  @protected
  HexagonShape createShape() => HexagonShape(_radius);

  /// Every shape of the catalog in every colour, all equally likely.
  @override
  @protected
  RandomPieceSource<ColoredPiece> createPieceSource(IRandomSource random) =>
      RandomPieceSource([
        for (final shape in _catalog)
          for (final color in TileColor.values) ColoredPiece(shape, color),
      ], random);

  @override
  @protected
  LinesRules createRules(
    IBoardShape shape,
    IPieceSource<ColoredPiece> pieces,
    IRandomSource random,
  ) => LinesRules(shape: shape, pieces: pieces);

  @override
  @protected
  Optional<IScoringPolicy<LinesState>> createScoring() => Optional.of(_scoring);
}
