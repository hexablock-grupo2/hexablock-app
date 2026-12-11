import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';
import 'package:hexablock_app/frameworks/rendering/outline_painter.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/paint_to_pixels.dart';

const double _cell = 100;
const Size _box = Size(200, 200);
const Offset _center = Offset(100, 100);

/// The corners of the line in the middle of the outline.
final _corners = const HexLayout(
  size: _cell * 0.82,
  origin: _center,
).cornersOf(0, 0);

Offset _middleOfSide(int i) => (_corners[i] + _corners[(i + 1) % 6]) / 2;

Future<RenderedPixels> _painted(
  WidgetTester tester, {
  required bool fits,
  bool filled = true,
}) => paintToPixels(
  tester,
  OutlinePainter(
    centers: const [_center],
    cellSize: _cell,
    fits: fits,
    cues: HexaTheme.dark.cues,
    filled: filled,
  ),
  _box,
);

int _colorAt(RenderedPixels pixels, Offset point) =>
    pixels.colorAt(point.dx.round(), point.dy.round());

void main() {
  final cues = HexaTheme.dark.cues;
  final green = cues.fits.toARGB32();
  final red = cues.refused.toARGB32();
  final edge = cues.outlineEdge.toARGB32();

  testWidgets('should_draw_a_solid_outline_when_the_piece_fits', (
    tester,
  ) async {
    // Arrange

    // Act
    final pixels = await _painted(tester, fits: true);

    // Assert
    for (var i = 0; i < 6; i++) {
      expect(_colorAt(pixels, _corners[i]), green);
      expect(_colorAt(pixels, _middleOfSide(i)), green);
    }
  });

  testWidgets('should_draw_a_dashed_outline_when_it_does_not_fit', (
    tester,
  ) async {
    // Arrange

    // Act
    final pixels = await _painted(tester, fits: false);

    // Assert
    for (var i = 0; i < 6; i++) {
      expect(_colorAt(pixels, _corners[i]), red);
      expect(_colorAt(pixels, _middleOfSide(i)), isNot(red));
    }
  });

  testWidgets('should_leave_the_gaps_empty_when_the_outline_is_dashed', (
    tester,
  ) async {
    // Arrange
    // Across the whole line and its dark edge.
    const steps = [-11, -6, 0, 6, 11];

    // Act
    final pixels = await _painted(tester, fits: false);

    // Assert
    for (var i = 0; i < 6; i++) {
      final middle = _middleOfSide(i);
      final out = (middle - _center) / (middle - _center).distance;
      for (final step in steps) {
        expect(_colorAt(pixels, middle + out * step.toDouble()), 0);
      }
    }
  });

  testWidgets('should_have_a_dark_edge_when_it_is_drawn', (tester) async {
    // Arrange
    // Half the line, 9.5, and half of its edge, 1.75.
    final top = _corners[0] + (_corners[1] - _corners[0]) / 2;
    final out = (top - _center) / (top - _center).distance;

    // Act
    final pixels = await _painted(tester, fits: true);

    // Assert
    expect(_colorAt(pixels, top + out * 11.25), edge);
    expect(_colorAt(pixels, top - out * 11.25), edge);
  });

  for (final fits in [true, false]) {
    testWidgets('should_tint_the_cell_only_when_filled_and_fits_is_$fits', (
      tester,
    ) async {
      // Arrange

      // Act
      final tinted = await _painted(tester, fits: fits);
      final hollow = await _painted(tester, fits: fits, filled: false);

      // Assert
      expect(_colorAt(tinted, _center) >>> 24, closeTo(102, 1));
      expect(_colorAt(hollow, _center), 0);
    });
  }
}
