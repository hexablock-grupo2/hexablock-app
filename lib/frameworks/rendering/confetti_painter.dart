import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Coloured papers that fall from the top after a win.
class ConfettiPainter extends CustomPainter {
  const ConfettiPainter({required this.elapsed, required this.colors});

  static const Duration _length = Duration(milliseconds: 1300);
  static const int _count = 46;
  static const Rect _paper = Rect.fromLTWH(-4, -3, 8, 6);

  /// How long ago they started to fall.
  final Duration elapsed;

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final done = elapsed.inMicroseconds / _length.inMicroseconds;
    if (done >= 1) {
      return;
    }
    // The same seed every time, so each paper keeps its own way down.
    final random = math.Random(46);
    for (var i = 0; i < _count; i++) {
      final across = random.nextDouble();
      final delay = random.nextDouble() * 0.25;
      final speed = 0.7 + random.nextDouble() * 0.5;
      final swing = random.nextDouble() * 7;
      final fallen = done - delay;
      if (fallen <= 0) {
        continue;
      }
      canvas
        ..save()
        ..translate(
          across * size.width + 10 * math.sin(fallen * 8 + swing),
          fallen * speed * size.height * 1.3 - 10,
        )
        ..rotate(fallen * 9 + swing)
        ..drawRect(
          _paper,
          Paint()
            ..color = colors[i % colors.length].withValues(
              alpha: 1 - done * done,
            ),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter oldDelegate) =>
      oldDelegate.elapsed != elapsed || oldDelegate.colors != colors;
}
