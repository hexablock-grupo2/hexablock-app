import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import 'fit_level.dart';
import 'fit_move.dart';
import 'fit_piece.dart';
import 'fit_rules.dart';
import 'fit_star_rating.dart';
import 'fit_state.dart';
import 'piece_id.dart';

/// Builds the Hexa Fit family for one level (Abstract Factory): the level's
/// figure as the board, the level's pieces as a fixed source, the Fit rules
/// and the star rating with the level's limits. No scoring: Hexa Fit gives
/// no points, only stars (§1.2).
final class HexaFitFactory
    extends GameVariantFactory<PieceId, FitMove, FitState, FitPiece> {
  const HexaFitFactory(this._level);

  static const GameId id = GameId('hexa-fit');

  final FitLevel _level;

  @override
  GameId gameId() => id;

  @override
  Optional<LevelId> levelId() => Optional.of(_level.id);

  /// Undo without limit, redo and a stopwatch for the stars (§1.5).
  @override
  VariantCapabilities capabilities() => VariantCapabilities(
    undo: const Optional.of(UnlimitedUndo()),
    redo: true,
    timed: true,
  );

  @override
  @protected
  FigureShape createShape() => _level.figure;

  /// The level's pieces, in order. Hexa Fit uses no randomness.
  @override
  @protected
  FixedPieceSource<FitPiece> createPieceSource(IRandomSource random) =>
      FixedPieceSource(_level.pieces);

  @override
  @protected
  FitRules createRules(
    IBoardShape shape,
    IPieceSource<FitPiece> pieces,
    IRandomSource random,
  ) => FitRules(level: _level, pieces: pieces);

  /// No points: Hexa Fit is measured in stars (team decision).
  @override
  @protected
  Optional<IScoringPolicy<FitState>> createScoring() => const Optional.empty();

  @override
  @protected
  Optional<IStarRating<FitState>> createStarRating() =>
      Optional.of(FitStarRating(_level.thresholds));
}
