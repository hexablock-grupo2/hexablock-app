import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import 'merge_rules.dart';
import 'merge_scoring.dart';
import 'merge_state.dart';
import 'number_tile.dart';
import 'slide.dart';

/// Builds the Hexa Merge family (Abstract Factory): a hexagon of radius 2,
/// new tiles of 2 or 4, the Merge rules and the Merge scoring.
///
/// Board size and scoring are configuration: another size or another
/// scoring policy needs no new class (§3.1).
final class HexaMergeFactory
    extends GameVariantFactory<NumberTile, Slide, MergeState, NumberTile> {
  const HexaMergeFactory({
    this._radius = 2,
    this._scoring = const MergeScoring(),
  });

  static const GameId id = GameId('hexa-merge');

  final int _radius;
  final IScoringPolicy<MergeState> _scoring;

  @override
  GameId gameId() => id;

  /// Hexa Merge has no levels.
  @override
  Optional<LevelId> levelId() => const Optional.empty();

  /// Undo of the last move, once per game; no redo and no stopwatch.
  @override
  VariantCapabilities capabilities() =>
      VariantCapabilities(undo: Optional.of(LimitedUndo(moves: 1, uses: 1)));

  @override
  @protected
  HexagonShape createShape() => HexagonShape(_radius);

  /// New tiles as in 2048: a 4 one time in ten, otherwise a 2.
  @override
  @protected
  RandomPieceSource<NumberTile> createPieceSource(IRandomSource random) =>
      RandomPieceSource([
        for (var i = 0; i < 9; i++) NumberTile(2),
        NumberTile(4),
      ], random);

  @override
  @protected
  MergeRules createRules(
    IBoardShape shape,
    IPieceSource<NumberTile> pieces,
    IRandomSource random,
  ) => MergeRules(shape: shape, spawns: pieces, random: random);

  @override
  @protected
  Optional<IScoringPolicy<MergeState>> createScoring() => Optional.of(_scoring);
}
