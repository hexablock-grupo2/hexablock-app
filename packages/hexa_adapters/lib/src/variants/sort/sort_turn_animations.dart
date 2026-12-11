import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/board_view_mapper.dart';
import '../../presentation/mappers/turn_animation_mapper.dart';
import '../../presentation/views/cell_view.dart';
import '../../presentation/views/turn_animation.dart';

/// Shows a Hexa Sort turn: the stack drops in, each chip of the cascade hops
/// from one stack to the next, and ten chips of one colour rise and leave.
///
/// Every link of the cascade is faster than the one before, down to a limit,
/// so a long chain never makes the player wait.
final class SortTurnAnimations implements ITurnAnimationMapper<SortState> {
  const SortTurnAnimations(this._cells);

  final BoardViewMapper<ColorStack> _cells;

  @override
  TurnAnimation toAnimation(
    SortState before,
    List<GameEvent> events,
    SortState after,
  ) {
    final turn = _SortTurn(_cells, before.board());
    for (final event in events) {
      switch (event) {
        case StackPlaced(:final at):
          turn.place(at, before.next);
        case StackMerged():
          turn.merge(event);
        case StackCompleted():
          turn.complete(event);
        default:
          break;
      }
    }
    return turn.toAnimation();
  }

  @override
  Set<String> sounds() => const {
    'place',
    'complete',
    'step-1',
    'step-2',
    'step-3',
    'step-4',
    'step-5',
    'step-6',
    'step-7',
    'step-8',
  };
}

/// The steps of one turn, built event by event on a copy of the board. Times
/// are in milliseconds until they are written into the animation.
final class _SortTurn {
  _SortTurn(this._cells, this._board);

  static const double _placeEnd = 130;
  static const double _placeSound = 120;
  static const double _chainStart = 330;
  static const double _hop = 190;
  static const double _gap = 85;
  static const double _linkPause = 50;
  static const double _slowest = 0.45;
  static const double _acceleration = 0.85;
  static const double _pointsBeforeEnd = 60;
  static const int _chipsToComplete = 10;
  static const double _flash = 140;
  static const double _completeSound = 120;
  static const double _riseEvery = 26;
  static const double _rise = 230;
  static const double _burstLength = 130;
  static const double _afterRises = 320;
  static const int _lastStep = 8;

  final BoardViewMapper<ColorStack> _cells;
  HexBoard<ColorStack> _board;

  final _looks = <LookChange>[];
  final _flights = <Flight>[];
  final _effects = <CellEffect>[];
  final _cues = <SoundCue>[];
  Optional<PointsSpot> _points = const Optional.empty();

  /// When the next step of the chain starts.
  double _clock = 0;

  /// How fast the current link goes, as a share of the first one.
  double _speed = 1;
  int _links = 0;

  /// How many chips have landed: the next one plays the next step sound.
  int _landed = 0;

  void place(HexCoord at, ColorStack stack) {
    if (!_board.isEmptyAt(at)) {
      return;
    }
    _board = _board.put(at, stack);
    _looks.add(LookChange(at: _ms(0), look: _look(at)));
    _effects.add(
      CellEffect(
        q: at.q,
        r: at.r,
        motion: CellMotion.drop,
        start: _ms(0),
        length: _ms(_placeEnd),
      ),
    );
    _cues.add(SoundCue(at: _ms(_placeSound), sound: 'place', buzz: Buzz.light));
    _clock = _chainStart;
  }

  /// The chips of one link hop one after the other.
  void merge(StackMerged event) {
    if (_links > 0) {
      _speed = _speed * _acceleration < _slowest
          ? _slowest
          : _speed * _acceleration;
    }
    _links++;
    final hop = _hop * _speed;
    final gap = _gap * _speed;
    for (var chip = 0; chip < event.count; chip++) {
      final giver = _board.cellAt(event.from);
      final receiver = _board.cellAt(event.into);
      if (giver is! Present<ColorStack> || receiver is! Present<ColorStack>) {
        return;
      }
      final leaves = _clock + chip * gap;
      final lands = leaves + hop;
      _flights.add(
        Flight(
          look: _chip(event.from, event.color),
          toQ: event.into.q,
          toR: event.into.r,
          path: FlightPath.hop,
          start: _ms(leaves),
          length: _ms(hop),
          fromLayer: _layersAt(event.from) - 1,
          toLayer: _layersAt(event.into),
        ),
      );
      _setStack(event.from, giver.value.withoutTop(1));
      _looks.add(LookChange(at: _ms(leaves), look: _look(event.from)));
      _setStack(
        event.into,
        Optional.of(receiver.value.withOnTop(event.color, 1)),
      );
      _looks.add(LookChange(at: _ms(lands), look: _look(event.into)));
      _cues.add(SoundCue(at: _ms(lands), sound: _step(_landed++)));
    }
    _clock += event.count * gap + hop + _linkPause * _speed;
    _points = Optional.of(
      PointsSpot(
        at: _ms(_clock - _pointsBeforeEnd),
        q: event.into.q,
        r: event.into.r,
      ),
    );
  }

  /// The top ten chips flash, then rise one after the other.
  void complete(StackCompleted event) {
    if (_board.cellAt(event.at) is! Present<ColorStack>) {
      return;
    }
    final start = _clock;
    _effects.add(
      CellEffect(
        q: event.at.q,
        r: event.at.r,
        motion: CellMotion.flash,
        start: _ms(start),
        length: _ms(_flash),
      ),
    );
    _cues.add(
      SoundCue(
        at: _ms(start + _completeSound),
        sound: 'complete',
        buzz: Buzz.medium,
      ),
    );
    _points = Optional.of(
      PointsSpot(at: _ms(start + _completeSound), q: event.at.q, r: event.at.r),
    );
    for (var chip = 0; chip < _chipsToComplete; chip++) {
      final stack = _board.cellAt(event.at);
      if (stack is! Present<ColorStack>) {
        break;
      }
      final leaves = start + _flash + chip * _riseEvery * _speed;
      final layers = _layersAt(event.at) - 1;
      _flights.add(
        Flight(
          look: _chip(event.at, stack.value.topColor()),
          toQ: event.at.q,
          toR: event.at.r,
          path: FlightPath.rise,
          start: _ms(leaves),
          length: _ms(_rise),
          fromLayer: layers,
          toLayer: layers,
        ),
      );
      _setStack(event.at, stack.value.withoutTop(1));
      _looks.add(LookChange(at: _ms(leaves), look: _look(event.at)));
      if (chip % 3 == 0) {
        _effects.add(
          CellEffect(
            q: event.at.q,
            r: event.at.r,
            motion: CellMotion.squash,
            start: _ms(leaves),
            length: _ms(_burstLength),
            burst: true,
          ),
        );
      }
    }
    _clock = start + _flash + _afterRises * _speed;
  }

  TurnAnimation toAnimation() => TurnAnimation(
    length: _lengthOf(),
    looks: _looks,
    flights: _flights,
    effects: _effects,
    cues: _cues,
    pointsAt: _points,
  );

  /// When the last step ends.
  Duration _lengthOf() {
    var end = Duration.zero;
    void reach(Duration time) {
      if (time > end) {
        end = time;
      }
    }

    for (final look in _looks) {
      reach(look.at);
    }
    for (final flight in _flights) {
      reach(flight.start + flight.length);
    }
    for (final effect in _effects) {
      reach(effect.start + effect.length);
    }
    for (final cue in _cues) {
      reach(cue.at);
    }
    if (_points case Present(value: final spot)) {
      reach(spot.at);
    }
    return end;
  }

  CellView _look(HexCoord at) => _cells.cellAt(_board, at);

  /// A single chip of [color], drawn at [at].
  CellView _chip(HexCoord at, TileColor color) =>
      _cells.cellAt(_board.put(at, ColorStack.of(color, 1)), at);

  int _layersAt(HexCoord at) => _look(at).layers.length;

  void _setStack(HexCoord at, Optional<ColorStack> stack) {
    _board = switch (stack) {
      Present(:final value) => _board.put(at, value),
      Empty() => _board.clear(at),
    };
  }

  /// The sound of the [landed]-th chip: a ladder that stays on its last step.
  static String _step(int landed) =>
      'step-${landed < _lastStep ? landed + 1 : _lastStep}';

  static Duration _ms(double milliseconds) =>
      Duration(microseconds: (milliseconds * 1000).round());
}
