import 'dart:math' as math;

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/hexa_theme.dart';
import 'cell_painter.dart';
import 'hex_board_painter.dart';
import 'hex_layout.dart';

/// How a game ended, as its board shows it.
@immutable
class BoardEnding {
  const BoardEnding({required this.won, required this.time});

  final bool won;

  /// How long ago the moment after the last move started.
  final Animation<Duration> time;
}

/// Draws the board of a game that ended, the same way for every variant:
/// after a win a wave goes out from the middle; after a defeat the pieces
/// turn grey from the top row down.
class EndingBoardPainter extends CustomPainter {
  EndingBoardPainter({
    required this.board,
    required this.ending,
    required this.theme,
    required this.layout,
    required this.lessMotion,
  }) : super(repaint: ending.time);

  /// How much later each ring or row starts, and how long one takes.
  static const int _stepMs = 70;
  static const int _ringMs = 280;
  static const int _rowMs = 350;

  final BoardView board;
  final BoardEnding ending;
  final HexaTheme theme;
  final HexLayout layout;

  /// Whether the player asked the phone to remove animations: pieces still
  /// turn grey, but nothing moves.
  final bool lessMotion;

  @override
  void paint(Canvas canvas, Size size) => HexBoardPainter(
    board: board,
    theme: theme,
    layout: layout,
    poses: ending.won ? _wave() : _greyRows(),
  ).paint(canvas, size);

  Iterable<CellView> get _pieces => board.cells.where(
    (cell) =>
        cell.color.isPresent || cell.label.isPresent || cell.layers.isNotEmpty,
  );

  /// How much of a cell's part is done, from 0 to 1, when it starts after
  /// [steps] and takes [lengthMs].
  double _share(int steps, int lengthMs) {
    final ms = ending.time.value.inMicroseconds / 1000 - steps * _stepMs;
    return (ms / lengthMs).clamp(0, 1);
  }

  Map<(int, int), CellPose> _wave() {
    if (lessMotion || board.cells.isEmpty) {
      return const {};
    }
    final count = board.cells.length;
    final middleQ = board.cells.fold(0, (sum, cell) => sum + cell.q) / count;
    final middleR = board.cells.fold(0, (sum, cell) => sum + cell.r) / count;
    final poses = <(int, int), CellPose>{};
    for (final cell in _pieces) {
      final (dq, dr) = (cell.q - middleQ, cell.r - middleR);
      final ring = ((dq.abs() + dr.abs() + (dq + dr).abs()) / 2).round();
      final p = _share(ring, _ringMs);
      if (p > 0 && p < 1) {
        poses[(cell.q, cell.r)] = CellPose(
          scale: 1 + 0.22 * math.sin(math.pi * p),
        );
      }
    }
    return poses;
  }

  Map<(int, int), CellPose> _greyRows() {
    final poses = <(int, int), CellPose>{};
    if (board.cells.isEmpty) {
      return poses;
    }
    final top = board.cells.map((cell) => cell.r).reduce(math.min);
    for (final cell in _pieces) {
      final p = _share(cell.r - top, _rowMs);
      if (p > 0) {
        poses[(cell.q, cell.r)] = lessMotion
            ? CellPose(lost: p.roundToDouble())
            : CellPose(lost: p, offset: Offset(0, 0.12 * p));
      }
    }
    return poses;
  }

  @override
  bool shouldRepaint(EndingBoardPainter oldDelegate) =>
      oldDelegate.board != board ||
      oldDelegate.ending.won != ending.won ||
      oldDelegate.ending.time != ending.time ||
      oldDelegate.theme != theme ||
      oldDelegate.layout != layout ||
      oldDelegate.lessMotion != lessMotion;
}
