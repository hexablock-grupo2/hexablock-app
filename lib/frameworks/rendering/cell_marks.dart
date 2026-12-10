import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A small shape drawn on a coloured cell, so that colour is never the only
/// way to tell two cells apart.
enum CellMark { dot, ring, triangle, square, diamond, plus, cross, bar }

/// Draws [mark] centred at [center], inside a circle of [radius].
void paintMark(
  Canvas canvas,
  CellMark mark,
  Offset center,
  double radius,
  Color color,
) {
  final fill = Paint()..color = color;
  final stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = radius * 0.45
    ..strokeCap = StrokeCap.round;
  switch (mark) {
    case CellMark.dot:
      canvas.drawCircle(center, radius * 0.75, fill);
    case CellMark.ring:
      canvas.drawCircle(center, radius * 0.7, stroke);
    case CellMark.triangle:
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy - radius)
          ..lineTo(center.dx + radius * 0.95, center.dy + radius * 0.7)
          ..lineTo(center.dx - radius * 0.95, center.dy + radius * 0.7)
          ..close(),
        fill,
      );
    case CellMark.square:
      canvas.drawRect(
        Rect.fromCenter(
          center: center,
          width: radius * 1.5,
          height: radius * 1.5,
        ),
        fill,
      );
    case CellMark.diamond:
      final reach = radius * math.sqrt2 * 0.7;
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy - reach)
          ..lineTo(center.dx + reach, center.dy)
          ..lineTo(center.dx, center.dy + reach)
          ..lineTo(center.dx - reach, center.dy)
          ..close(),
        fill,
      );
    case CellMark.plus:
      canvas
        ..drawLine(
          center + Offset(0, -radius * 0.8),
          center + Offset(0, radius * 0.8),
          stroke,
        )
        ..drawLine(
          center + Offset(-radius * 0.8, 0),
          center + Offset(radius * 0.8, 0),
          stroke,
        );
    case CellMark.cross:
      final arm = radius * 0.6;
      canvas
        ..drawLine(
          center + Offset(-arm, -arm),
          center + Offset(arm, arm),
          stroke,
        )
        ..drawLine(
          center + Offset(-arm, arm),
          center + Offset(arm, -arm),
          stroke,
        );
    case CellMark.bar:
      canvas.drawLine(
        center + Offset(-radius * 0.85, 0),
        center + Offset(radius * 0.85, 0),
        stroke,
      );
  }
}
