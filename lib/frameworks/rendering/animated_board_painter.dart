import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/hexa_theme.dart';
import 'cell_painter.dart';
import 'cell_palette.dart';
import 'hex_board_painter.dart';
import 'hex_layout.dart';

/// Draws a [TurnAnimation] at the moment [time] says, the same way for every
/// variant: the board with its changes so far, the cells that move, what
/// travels over them and the bursts. Once the animation is over it draws the
/// real board.
class AnimatedBoardPainter extends CustomPainter {
  AnimatedBoardPainter({
    required this.before,
    required this.after,
    required this.turn,
    required this.time,
    required this.theme,
    required this.layout,
    required this.lessMotion,
  }) : _cells = CellPainter(theme),
       super(repaint: time);

  static const Duration _burstLength = Duration(milliseconds: 420);

  /// How many small pieces a burst has.
  static const int _burstPieces = 7;

  /// The boards before and after the turn.
  final BoardView before;
  final BoardView after;

  final TurnAnimation turn;

  /// How long ago the animation started.
  final Animation<Duration> time;

  final HexaTheme theme;
  final HexLayout layout;

  /// Whether the player asked the phone to remove animations: everything
  /// jumps to its place, in the same order and at the same time.
  final bool lessMotion;

  final CellPainter _cells;

  /// How long there is something to draw: until [turn] ends, or its last
  /// burst if that is later.
  static Duration lengthOf(TurnAnimation turn) {
    var length = turn.length;
    for (final effect in turn.effects) {
      final end = effect.start + _burstLength;
      if (effect.burst && end > length) {
        length = end;
      }
    }
    return length;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final now = time.value;
    final over = now >= turn.length;
    HexBoardPainter(
      board: over ? after : _boardAt(now),
      theme: theme,
      layout: layout,
      poses: over || lessMotion ? const {} : _posesAt(now),
    ).paint(canvas, size);
    if (!over) {
      for (final flight in turn.flights) {
        if (_isOn(now, flight.start, flight.length)) {
          _drawFlight(canvas, flight, _share(now, flight.start, flight.length));
        }
      }
    }
    if (!lessMotion) {
      for (var i = 0; i < turn.effects.length; i++) {
        final effect = turn.effects[i];
        if (effect.burst && _isOn(now, effect.start, _burstLength)) {
          _drawBurst(
            canvas,
            effect,
            i,
            _share(now, effect.start, _burstLength),
          );
        }
      }
    }
  }

  static bool _isOn(Duration now, Duration start, Duration length) =>
      now >= start && now < start + length;

  /// How much of something that takes [length] is done, from 0 to 1.
  static double _share(Duration now, Duration start, Duration length) =>
      (now - start).inMicroseconds / length.inMicroseconds;

  /// The board before the turn, with every change up to [now].
  BoardView _boardAt(Duration now) {
    final cells = {for (final cell in before.cells) (cell.q, cell.r): cell};
    for (final change in turn.looks) {
      if (change.at <= now) {
        cells[(change.look.q, change.look.r)] = change.look;
      }
    }
    return BoardView([...cells.values], cellsCanStack: before.cellsCanStack);
  }

  Map<(int, int), CellPose> _posesAt(Duration now) => {
    for (final effect in turn.effects)
      if (_isOn(now, effect.start, effect.length))
        (effect.q, effect.r): _poseOf(
          effect.motion,
          _share(now, effect.start, effect.length),
        ),
  };

  /// The cell in the middle of [motion], when [p] of it is done.
  static CellPose _poseOf(CellMotion motion, double p) {
    final swell = math.sin(math.pi * p);
    return switch (motion) {
      CellMotion.drop => CellPose(
        scale: 1.2 - 0.2 * _speedUp(p),
        offset: Offset(0, -0.4 * (1 - _speedUp(p))),
      ),
      CellMotion.squash => CellPose(scale: 1 - 0.1 * swell),
      CellMotion.flash => CellPose(flash: p),
      CellMotion.pop => CellPose(
        scale: p < 0.25 ? 1 + p : 1.25 * (1 - p) / 0.75,
        flash: 1,
      ),
      CellMotion.bump => CellPose(
        scale: 1 + 0.28 * swell,
        flash: 0.7 * (1 - p),
      ),
      CellMotion.snap => CellPose(
        scale: 1 + 0.08 * swell,
        flash: 0.6 * (1 - p),
      ),
      CellMotion.appear => CellPose(scale: _overshoot(p)),
    };
  }

  void _drawFlight(Canvas canvas, Flight flight, double share) {
    // Without motion it stays where it was and then is where it lands.
    final p = lessMotion ? share.roundToDouble() : share;
    final (along, pose) = switch (flight.path) {
      FlightPath.slide => (_slowEnds(p), CellPose.still),
      FlightPath.hop => (
        p,
        CellPose(offset: Offset(0, -0.9 * math.sin(math.pi * p))),
      ),
      FlightPath.rise => (
        0.0,
        CellPose(
          scale: 1 - 0.8 * _speedUp(p),
          opacity: 1 - _speedUp(p),
          offset: Offset(0, -2.4 * _speedUp(p)),
        ),
      ),
    };
    double between(num from, num to) => from + (to - from) * along;
    final height = between(
      CellPainter.heightOver(flight.fromLayer),
      CellPainter.heightOver(flight.toLayer),
    );
    _cells.paint(
      canvas,
      flight.look,
      center:
          layout.pointAt(
            between(flight.look.q, flight.toQ),
            between(flight.look.r, flight.toR),
          ) -
          Offset(0, height * layout.size),
      size: layout.size,
      pose: pose,
    );
  }

  /// Small pieces of the cell's colour that fly out and fall. [seed] makes
  /// them fly the same way in every frame.
  void _drawBurst(Canvas canvas, CellEffect effect, int seed, double p) {
    final center = layout.centerOf(effect.q, effect.r);
    final random = math.Random(seed);
    final paint = Paint()..color = _colorAt(effect).withValues(alpha: 1 - p);
    for (var i = 0; i < _burstPieces; i++) {
      final reach = Offset.fromDirection(
        random.nextDouble() * 2 * math.pi,
        0.8 + random.nextDouble() * 1.6,
      );
      final radius = 0.08 + random.nextDouble() * 0.12;
      final place = reach * _slowDown(p) + Offset(0, 0.6 * p * p);
      canvas.drawCircle(
        center + place * layout.size,
        radius * layout.size,
        paint,
      );
    }
  }

  /// The colour of the cell of [effect] when it starts.
  Color _colorAt(CellEffect effect) {
    final palette = CellPalette(theme);
    for (final cell in _boardAt(effect.start).cells) {
      if (cell.q == effect.q && cell.r == effect.r) {
        return palette.colorFor(switch (cell.color) {
          Present(value: final token) => token,
          Empty() => cell.layers.lastOrNull,
        });
      }
    }
    return palette.colorFor(null);
  }

  static double _speedUp(double p) => p * p;

  static double _slowDown(double p) => 1 - math.pow(1 - p, 3).toDouble();

  static double _slowEnds(double p) =>
      p < 0.5 ? 2 * p * p : 1 - 2 * (1 - p) * (1 - p);

  /// Goes a little over 1 and comes back to it.
  static double _overshoot(double p) =>
      1 + 2.7 * math.pow(p - 1, 3) + 1.7 * math.pow(p - 1, 2);

  @override
  bool shouldRepaint(AnimatedBoardPainter oldDelegate) =>
      oldDelegate.before != before ||
      oldDelegate.after != after ||
      oldDelegate.turn != turn ||
      oldDelegate.time != time ||
      oldDelegate.theme != theme ||
      oldDelegate.layout != layout ||
      oldDelegate.lessMotion != lessMotion;
}
