import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../presentation/mappers/board_view_mapper.dart';
import '../../presentation/mappers/turn_animation_mapper.dart';
import '../../presentation/views/cell_view.dart';
import '../../presentation/views/turn_animation.dart';
import '../shared/turn_steps.dart';

/// Shows a Hexa Lines turn: the piece drops in and is seen, then the full
/// lines flash and burst cell by cell, in the order of the lines.
///
/// A piece that completes a line is not on the board after the turn, so its
/// cells come from the event, not from the boards.
final class LinesTurnAnimations implements ITurnAnimationMapper<LinesState> {
  const LinesTurnAnimations(this._cells);

  final BoardViewMapper<TileColor> _cells;

  @override
  TurnAnimation toAnimation(
    LinesState before,
    List<GameEvent> events,
    LinesState after,
  ) {
    final turn = _LinesTurn(_cells, before.board());
    for (final event in events) {
      switch (event) {
        case PiecePlaced():
          turn.place(event);
        case LineCleared():
          turn.clear(event);
        default:
          break;
      }
    }
    return turn.toAnimation();
  }

  @override
  Set<String> sounds() => const {'place', 'complete', ...stepSounds};
}

/// The steps of one turn, built event by event on a copy of the board. Times
/// are in milliseconds until they are written into the animation.
final class _LinesTurn {
  _LinesTurn(this._cells, this._board);

  static const double _dropEnd = 130;
  static const double _squashLength = 110;
  static const double _placeSound = 120;
  static const double _pointsOfPiece = 140;
  static const double _linesStart = 330;
  static const double _cellGap = 30;
  static const double _cellGapOfBigClear = 20;
  static const int _bigClear = 9;
  static const double _flash = 100;
  static const double _pop = 170;
  static const double _stepAfterStart = 60;
  static const double _completeAfterLast = 80;
  static const double _pointsAtShare = 0.6;

  final BoardViewMapper<TileColor> _cells;
  HexBoard<TileColor> _board;

  final _looks = <LookChange>[];
  final _effects = <CellEffect>[];
  final _cues = <SoundCue>[];
  Optional<PointsSpot> _points = const Optional.empty();

  void place(PiecePlaced event) {
    final color = event.color;
    final cells = [
      for (final at in event.at)
        if (_board.isEmptyAt(at)) at,
    ];
    if (color is! Present<TileColor> || cells.isEmpty) {
      return;
    }
    for (final at in cells) {
      _board = _board.put(at, color.value);
      _looks.add(LookChange(at: millis(0), look: _look(at)));
      _effects.add(
        CellEffect(
          q: at.q,
          r: at.r,
          motion: CellMotion.drop,
          start: millis(0),
          length: millis(_dropEnd),
        ),
      );
      _effects.add(
        CellEffect(
          q: at.q,
          r: at.r,
          motion: CellMotion.squash,
          start: millis(_dropEnd),
          length: millis(_squashLength),
        ),
      );
    }
    _cues.add(
      SoundCue(at: millis(_placeSound), sound: 'place', buzz: Buzz.light),
    );
    final middle = cells[cells.length >> 1];
    _points = Optional.of(
      PointsSpot(at: millis(_pointsOfPiece), q: middle.q, r: middle.r),
    );
  }

  /// Each cell of the lines flashes, then pops. A cell in two lines goes
  /// once, with the first.
  void clear(LineCleared event) {
    final gone = <HexCoord>[];
    final lineOf = <int>[];
    for (final (index, line) in event.lines.indexed) {
      for (final at in line.cells) {
        if (!gone.contains(at)) {
          gone.add(at);
          lineOf.add(index);
        }
      }
    }
    if (gone.isEmpty) {
      return;
    }
    final gap = gone.length > _bigClear ? _cellGapOfBigClear : _cellGap;
    for (final (index, at) in gone.indexed) {
      final start = _linesStart + index * gap;
      _effects.add(
        CellEffect(
          q: at.q,
          r: at.r,
          motion: CellMotion.flash,
          start: millis(start),
          length: millis(_flash),
        ),
      );
      _effects.add(
        CellEffect(
          q: at.q,
          r: at.r,
          motion: CellMotion.pop,
          start: millis(start + _flash),
          length: millis(_pop),
          burst: true,
        ),
      );
      _board = _board.clear(at);
      _looks.add(
        LookChange(at: millis(start + _flash + _pop), look: _look(at)),
      );
      if (index.isEven) {
        _cues.add(
          SoundCue(
            at: millis(start + _stepAfterStart),
            sound: stepSound(index ~/ 2 + lineOf[index]),
          ),
        );
      }
    }
    final end = _linesStart + gone.length * gap;
    _cues.add(
      SoundCue(
        at: millis(end + _completeAfterLast),
        sound: 'complete',
        buzz: Buzz.medium,
      ),
    );
    final cells = event.lines[lineOf.first].cells;
    final middle = cells[cells.length >> 1];
    _points = Optional.of(
      PointsSpot(
        at: millis(_linesStart + gone.length * gap * _pointsAtShare),
        q: middle.q,
        r: middle.r,
      ),
    );
  }

  TurnAnimation toAnimation() => animationOf(
    looks: _looks,
    flights: const [],
    effects: _effects,
    cues: _cues,
    pointsAt: _points,
  );

  CellView _look(HexCoord at) => _cells.cellAt(_board, at);
}
