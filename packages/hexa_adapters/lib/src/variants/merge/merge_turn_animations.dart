import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/board_view_mapper.dart';
import '../../presentation/mappers/turn_animation_mapper.dart';
import '../../presentation/views/cell_view.dart';
import '../../presentation/views/turn_animation.dart';

/// Shows a Hexa Merge turn: every tile slides together, equal tiles join one
/// after the other, and the new tile pops in last.
final class MergeTurnAnimations implements ITurnAnimationMapper<MergeState> {
  const MergeTurnAnimations(this._cells);

  static const double _slide = 180;
  static const double _joinEvery = 90;
  static const double _joinLength = 190;
  static const double _joinSpeedUp = 0.85;
  static const double _joinFastest = 0.5;
  static const double _spawnPause = 60;
  static const double _spawnLength = 170;
  static const int _firstStep = 4;
  static const int _lastStep = 8;

  final BoardViewMapper<NumberTile> _cells;

  @override
  TurnAnimation toAnimation(
    MergeState before,
    List<GameEvent> events,
    MergeState after,
  ) {
    final looks = <LookChange>[];
    final flights = <Flight>[];
    final effects = <CellEffect>[];
    final cues = <SoundCue>[];
    var end = 0.0;

    final joins = <({TileMerged event, double start})>[
      for (final (index, event) in events.whereType<TileMerged>().indexed)
        (event: event, start: _joinStart(index)),
    ];

    // Every tile that moves leaves its cell and flies to the one it lands on.
    // The ones that join are joined later, so they land as they were.
    final landings = <HexCoord, CellView>{};
    for (final event in events.whereType<TilesSlid>()) {
      for (final move in event.moves) {
        if (move.from == move.to) {
          continue;
        }
        if (before.board().cellAt(move.from) case Present(value: final tile)) {
          flights.add(
            Flight(
              look: _cells.cellAt(before.board(), move.from),
              toQ: move.to.q,
              toR: move.to.r,
              path: FlightPath.slide,
              start: _ms(0),
              length: _ms(_slide),
            ),
          );
          looks.add(
            LookChange(
              at: _ms(0),
              look: CellView(q: move.from.q, r: move.from.r),
            ),
          );
          landings[move.to] = _cells.cellAt(
            before.board().put(move.to, tile),
            move.to,
          );
          end = _slide;
        }
      }
    }
    for (final MapEntry(key: at, value: look) in landings.entries) {
      final joinsAtOnce = joins.any(
        (join) => join.event.at == at && join.start == _slide,
      );
      if (!joinsAtOnce) {
        looks.add(LookChange(at: _ms(_slide), look: look));
      }
    }

    for (final (index, join) in joins.indexed) {
      final at = join.event.at;
      looks.add(
        LookChange(at: _ms(join.start), look: _cells.cellAt(after.board(), at)),
      );
      effects.add(
        CellEffect(
          q: at.q,
          r: at.r,
          motion: CellMotion.bump,
          start: _ms(join.start),
          length: _ms(_joinLength),
          burst: true,
        ),
      );
      cues.add(
        SoundCue(at: _ms(join.start), sound: _step(index), buzz: Buzz.light),
      );
      end = join.start + _joinLength;
    }

    for (final event in events.whereType<TileSpawned>()) {
      final start = end + _spawnPause;
      looks.add(
        LookChange(
          at: _ms(start),
          look: _cells.cellAt(after.board(), event.at),
        ),
      );
      effects.add(
        CellEffect(
          q: event.at.q,
          r: event.at.r,
          motion: CellMotion.appear,
          start: _ms(start),
          length: _ms(_spawnLength),
        ),
      );
      cues.add(SoundCue(at: _ms(start), sound: 'spawn'));
      end = start + _spawnLength;
    }

    return TurnAnimation(
      length: _ms(end),
      looks: looks,
      flights: flights,
      effects: effects,
      cues: cues,
      pointsAt: joins.isEmpty
          ? const Optional.empty()
          : Optional.of(
              PointsSpot(
                at: _ms(joins.last.start),
                q: joins.last.event.at.q,
                r: joins.last.event.at.r,
              ),
            ),
    );
  }

  @override
  Set<String> sounds() => const {
    'step-4',
    'step-5',
    'step-6',
    'step-7',
    'step-8',
    'spawn',
  };

  /// When the [index]-th join starts: each one a little sooner after the one
  /// before, so a long row of joins is not slow.
  static double _joinStart(int index) {
    var pace = 1.0;
    for (var i = 0; i < index; i++) {
      pace = pace * _joinSpeedUp < _joinFastest
          ? _joinFastest
          : pace * _joinSpeedUp;
    }
    return _slide + index * _joinEvery * pace;
  }

  /// The sound of the [index]-th join: a ladder that stays on its last step.
  static String _step(int index) {
    final step = _firstStep + index;
    return 'step-${step < _lastStep ? step : _lastStep}';
  }

  static Duration _ms(double milliseconds) =>
      Duration(microseconds: (milliseconds * 1000).round());
}
