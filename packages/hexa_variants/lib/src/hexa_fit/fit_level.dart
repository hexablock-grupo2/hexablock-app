import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../shared/invalid_level.dart';
import 'fit_piece.dart';
import 'piece_id.dart';
import 'star_thresholds.dart';

/// One Hexa Fit level: a figure to cover, the pieces that cover it exactly,
/// and the limits of its stars.
///
/// It can only be made by [FitLevelBuilder] (both live in this file, so the
/// constructor stays private): a level that exists is always valid.
final class FitLevel {
  FitLevel._(this.id, this.figure, Iterable<FitPiece> pieces, this.thresholds)
    : pieces = List.unmodifiable(pieces);

  final LevelId id;
  final FigureShape figure;
  final List<FitPiece> pieces;
  final StarThresholds thresholds;
}

/// Builds a [FitLevel] step by step from a level file, and checks it once
/// at the end (Builder).
///
/// Mutable while it is being filled in; [build] answers the level, or why
/// its data is not valid.
final class FitLevelBuilder {
  FitLevelBuilder(this._id);

  final LevelId _id;
  var _figure = <HexCoord>{};
  final List<FitPiece> _pieces = [];
  Optional<StarThresholds> _thresholds = const Optional.empty();

  /// The cells of the figure to cover. A cell given twice counts once.
  FitLevelBuilder withFigure(List<HexCoord> cells) {
    _figure = cells.toSet();
    return this;
  }

  FitLevelBuilder addPiece(PieceId id, Piece piece) {
    _pieces.add(FitPiece(id, piece));
    return this;
  }

  FitLevelBuilder withThresholds(StarThresholds thresholds) {
    _thresholds = Optional.of(thresholds);
    return this;
  }

  /// The level, or why its data is not valid: no figure, no pieces, two
  /// pieces with the same id, pieces that do not add up to the figure's
  /// size (§1.2: "su área total es igual al área de la figura"), or missing
  /// or impossible star limits.
  ///
  /// It does not check that the pieces can really be arranged to cover the
  /// figure: that is the level designer's job.
  Result<FitLevel, InvalidLevel> build() {
    final name = _id.value;
    if (_figure.isEmpty) {
      return Failure(InvalidLevel('$name: has no figure'));
    }
    if (_pieces.isEmpty) {
      return Failure(InvalidLevel('$name: has no pieces'));
    }
    if (_pieces.map((piece) => piece.id).toSet().length != _pieces.length) {
      return Failure(InvalidLevel('$name: two pieces share an id'));
    }
    final area = _pieces.fold(0, (sum, piece) => sum + piece.area());
    if (area != _figure.length) {
      return Failure(
        InvalidLevel(
          '$name: the pieces cover $area cells, the figure has '
          '${_figure.length}',
        ),
      );
    }
    switch (_thresholds) {
      case Empty():
        return Failure(InvalidLevel('$name: has no star limits'));
      case Present(value: final thresholds):
        if (thresholds.maxMoves < 1 || thresholds.maxTime <= Duration.zero) {
          return Failure(InvalidLevel('$name: star limits must be positive'));
        }
        return Success(
          FitLevel._(_id, FigureShape(_figure), _pieces, thresholds),
        );
    }
  }
}
