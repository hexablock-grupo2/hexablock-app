import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:meta/meta.dart';

import 'fit_level.dart';
import 'fit_move.dart';
import 'fit_piece.dart';
import 'fit_rules.dart';
import 'fit_scoring.dart';
import 'fit_state.dart';
import 'piece_id.dart';

/// Builds the Hexa Fit family for one level (Abstract Factory): the level's
/// figure as the board, the level's pieces as a fixed source, the Fit rules,
/// the Fit scoring with the level's limits, and the stars that its points
/// are worth.
final class HexaFitFactory
    extends GameVariantFactory<PieceId, FitMove, FitState, FitPiece> {
  const HexaFitFactory(this._level);

  static const GameId id = GameId('hexa-fit');

  final FitLevel _level;

  @override
  GameId gameId() => id;

  @override
  Optional<LevelId> levelId() => Optional.of(_level.id);

  /// Undo without limit, redo and a stopwatch for the points (§1.5).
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

  @override
  @protected
  FitScoring createScoring() => FitScoring(_level.thresholds);

  @override
  @protected
  Optional<IStarRating> createStarRating() =>
      const Optional.of(ScoreStarRating(FitScoring.starLimits));
}
