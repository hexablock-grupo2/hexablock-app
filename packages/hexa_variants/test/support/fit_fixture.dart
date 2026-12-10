import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import 'support.dart';

/// A line of three cells, the first piece of the test level.
const PieceId triple = PieceId(1);

/// Two cells side by side, the second piece of the test level.
const PieceId domino = PieceId(2);

/// The limits of the example in `docs/SCORING.md`: 10 moves and 60 seconds.
const StarThresholds docLimits = StarThresholds(
  maxMoves: 10,
  maxTime: Duration(seconds: 60),
);

/// The level every Hexa Fit test plays:
///
///     (0,0) (1,0) (2,0)
///     (0,1) (1,1)
///
/// The triple covers the first row, the domino the second.
FitLevel fitLevel({StarThresholds thresholds = docLimits}) {
  final result = FitLevelBuilder(const LevelId('hexa-fit-1'))
      .withFigure(const [
        HexCoord(0, 0),
        HexCoord(1, 0),
        HexCoord(2, 0),
        HexCoord(0, 1),
        HexCoord(1, 1),
      ])
      .addPiece(
        triple,
        Piece(const [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0)]),
      )
      .addPiece(domino, Piece(const [HexCoord(0, 0), HexCoord(1, 0)]))
      .withThresholds(thresholds)
      .build();
  return switch (result) {
    Success(:final value) => value,
    Failure(:final error) => fail('Invalid test level: ${error.message}'),
  };
}

/// Places the triple on the first row.
const PlaceFitPiece placeTriple = PlaceFitPiece(triple, HexCoord(0, 0));

/// Places the domino, as it is at the start, on the second row.
const PlaceFitPiece placeDomino = PlaceFitPiece(domino, HexCoord(0, 1));

/// A session of the test level, from [thresholds].
GameSession<PieceId, FitMove, FitState> fitSession({
  StarThresholds thresholds = docLimits,
  int seed = 1,
}) =>
    HexaFitFactory(fitLevel(thresholds: thresholds))
        .createSession(seed, gameStart);
