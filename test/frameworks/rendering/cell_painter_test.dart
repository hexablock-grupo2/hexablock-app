import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/rendering/cell_painter.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/paint_to_pixels.dart';

const double _cell = 20;
const Size _box = Size(120, 120);
const Offset _middle = Offset(60, 60);

/// Labelled, so no mark covers the point the tests look at: the label is
/// blank.
const _blue = CellView(
  q: 7,
  r: 7,
  color: Optional.of('blue'),
  label: Optional.of(' '),
);

/// Paints one cell in the middle of a box.
class _OneCell extends CustomPainter {
  const _OneCell(this.cell, this.pose);

  final CellView cell;
  final CellPose pose;

  @override
  void paint(Canvas canvas, Size size) =>
      CellPainter(HexaTheme.dark)
          .paint(canvas, cell, center: _middle, size: _cell, pose: pose);

  @override
  bool shouldRepaint(_OneCell oldDelegate) => true;
}

Future<RenderedPixels> _painted(
  WidgetTester tester,
  CellView cell, [
  CellPose pose = CellPose.still,
]) => paintToPixels(tester, _OneCell(cell, pose), _box);

/// Red, green, blue and alpha at ([x], [y]), from 0 to 255.
List<int> _pixel(RenderedPixels pixels, int x, int y) {
  final at = (y * pixels.width + x) * 4;
  return pixels.list.sublist(at, at + 4);
}

void main() {
  testWidgets('should_draw_around_the_centre_when_the_cell_does_not_move', (
    tester,
  ) async {
    // Arrange
    final blue = HexaTheme.dark.pieceColors['blue']!;

    // Act
    final pixels = await _painted(tester, _blue);

    // Assert
    expect(_pixel(pixels, 60, 60), [
      (blue.r * 255).round(),
      (blue.g * 255).round(),
      (blue.b * 255).round(),
      255,
    ]);
    expect(pixels.isDrawn(60, 60 - 24), isFalse);
  });

  testWidgets('should_cover_more_when_the_cell_is_larger', (tester) async {
    // Arrange
    const larger = CellPose(scale: 1.5);

    // Act
    final pixels = await _painted(tester, _blue, larger);

    // Assert
    expect(pixels.isDrawn(60, 60 - 24), isTrue);
  });

  testWidgets('should_draw_nothing_when_the_cell_has_no_size', (tester) async {
    // Arrange
    const gone = CellPose(scale: 0);

    // Act
    final pixels = await _painted(tester, _blue, gone);

    // Assert
    expect(pixels.isDrawn(60, 60), isFalse);
  });

  testWidgets('should_be_see_through_when_the_cell_fades', (tester) async {
    // Arrange
    const half = CellPose(opacity: 0.5);

    // Act
    final pixels = await _painted(tester, _blue, half);

    // Assert
    expect(_pixel(pixels, 60, 60)[3], closeTo(128, 1));
  });

  testWidgets('should_be_white_when_the_cell_flashes', (tester) async {
    // Arrange
    const white = CellPose(flash: 1);

    // Act
    final pixels = await _painted(tester, _blue, white);

    // Assert
    expect(_pixel(pixels, 60, 60), [255, 255, 255, 255]);
  });

  testWidgets('should_draw_away_from_the_centre_when_the_cell_is_moved', (
    tester,
  ) async {
    // Arrange
    const above = CellPose(offset: Offset(0, -2));

    // Act
    final pixels = await _painted(tester, _blue, above);

    // Assert
    expect(pixels.isDrawn(60, 60), isFalse);
    expect(pixels.isDrawn(60, 60 - 2 * _cell.toInt()), isTrue);
  });

  testWidgets('should_rise_above_the_cell_when_it_is_a_pile', (tester) async {
    // Arrange
    const pile = CellView(q: 0, r: 0, layers: ['red', 'blue', 'red', 'blue']);

    // Act
    final pixels = await _painted(tester, pile);

    // Assert
    expect(pixels.isDrawn(60, 60 - 24), isTrue);
  });
}
