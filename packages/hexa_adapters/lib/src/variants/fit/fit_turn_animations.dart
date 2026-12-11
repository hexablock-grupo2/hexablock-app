import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/board_view_mapper.dart';
import '../../presentation/mappers/turn_animation_mapper.dart';
import '../../presentation/views/turn_animation.dart';
import '../shared/turn_steps.dart';

/// Shows a Hexa Fit turn: a piece drops onto the figure and snaps in, a piece
/// taken off rises and fades, and turning a piece only makes its sound.
///
/// The events say which piece, so the cells are the ones that hold it before
/// or after the turn.
final class FitTurnAnimations implements ITurnAnimationMapper<FitState> {
  const FitTurnAnimations(this._cells);

  static const double _dropEnd = 120;
  static const double _placeSound = 105;
  static const double _snapLength = 160;
  static const double _pointsAt = 200;
  static const double _riseLength = 240;

  final BoardViewMapper<PieceId> _cells;

  @override
  TurnAnimation toAnimation(
    FitState before,
    List<GameEvent> events,
    FitState after,
  ) {
    final looks = <LookChange>[];
    final flights = <Flight>[];
    final effects = <CellEffect>[];
    final cues = <SoundCue>[];
    var points = const Optional<PointsSpot>.empty();
    final won = events.whereType<GameOver>().isNotEmpty;

    for (final event in events) {
      switch (event) {
        case FitPiecePlaced(:final piece):
          final cells = _cellsOf(piece, after.board(), before.board());
          for (final at in cells) {
            looks.add(
              LookChange(at: millis(0), look: _cells.cellAt(after.board(), at)),
            );
            effects.add(
              CellEffect(
                q: at.q,
                r: at.r,
                motion: CellMotion.drop,
                start: millis(0),
                length: millis(_dropEnd),
              ),
            );
            effects.add(
              CellEffect(
                q: at.q,
                r: at.r,
                motion: CellMotion.snap,
                start: millis(_dropEnd),
                length: millis(_snapLength),
              ),
            );
          }
          if (cells.isNotEmpty) {
            cues.add(
              SoundCue(
                at: millis(_placeSound),
                sound: 'fit-place',
                buzz: Buzz.medium,
              ),
            );
            if (won) {
              points = Optional.of(
                PointsSpot(
                  at: millis(_pointsAt),
                  q: cells.first.q,
                  r: cells.first.r,
                ),
              );
            }
          }
        case FitPieceRemoved(:final piece):
          final cells = _cellsOf(piece, before.board(), after.board());
          for (final at in cells) {
            flights.add(
              Flight(
                look: _cells.cellAt(before.board(), at),
                toQ: at.q,
                toR: at.r,
                path: FlightPath.rise,
                start: millis(0),
                length: millis(_riseLength),
              ),
            );
            looks.add(
              LookChange(at: millis(0), look: _cells.cellAt(after.board(), at)),
            );
          }
          if (cells.isNotEmpty) {
            cues.add(
              SoundCue(at: millis(0), sound: 'fit-remove', buzz: Buzz.light),
            );
          }
        case FitPieceTurned():
          cues.add(SoundCue(at: millis(0), sound: 'turn'));
        default:
          break;
      }
    }
    return animationOf(
      looks: looks,
      flights: flights,
      effects: effects,
      cues: cues,
      pointsAt: points,
    );
  }

  @override
  Set<String> sounds() => const {'fit-place', 'fit-remove', 'turn'};

  /// The cells that hold [piece] on [holding] and not on [other], in the
  /// board's order.
  static List<HexCoord> _cellsOf(
    PieceId piece,
    HexBoard<PieceId> holding,
    HexBoard<PieceId> other,
  ) {
    final found = <HexCoord>[];
    final cells = holding.cells();
    for (
      var next = cells.next();
      next is Present<HexCoord>;
      next = cells.next()
    ) {
      final at = next.value;
      if (holding.cellAt(at) == Optional.of(piece) &&
          other.cellAt(at) != Optional.of(piece)) {
        found.add(at);
      }
    }
    return found;
  }
}
