import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/rendering/hexagon_painter.dart';
import 'package:hexablock_app/frameworks/theme/cell_finish.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/paint_to_pixels.dart';

const Size _box = Size(200, 200);
const double _size = 50;
const int _middle = 100;

const Color _face = Color(0xFF808080);
const Color _edge = Color(0xFF0000FF);

const _plain = CellFinish(edgeWidth: 0.06);

/// Paints one hexagon in the middle of the box.
class _Hexagon extends CustomPainter {
  const _Hexagon(this.finish, {this.inside = false});

  final CellFinish finish;
  final bool inside;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    HexagonPainter(finish)
        .paint(canvas, _size, face: _face, edge: _edge, inside: inside);
  }

  @override
  bool shouldRepaint(_Hexagon oldDelegate) => true;
}

Future<RenderedPixels> _painted(
  WidgetTester tester,
  CellFinish finish, {
  bool inside = false,
}) => paintToPixels(tester, _Hexagon(finish, inside: inside), _box);

void main() {
  testWidgets('should_have_a_face_and_an_edge_when_the_finish_is_plain', (
    tester,
  ) async {
    // Arrange
    const right = _middle + 40;

    // Act
    final pixels = await _painted(tester, _plain);

    // Assert
    expect(pixels.colorAt(_middle, _middle), _face.toARGB32());
    expect(pixels.colorAt(right - 1, _middle), _edge.toARGB32());
    expect(pixels.isDrawn(right + 5, _middle), isFalse);
  });

  testWidgets('should_have_no_edge_when_its_width_is_zero', (tester) async {
    // Arrange
    const finish = CellFinish(edgeWidth: 0);

    // Act
    final pixels = await _painted(tester, finish);

    // Assert
    expect(pixels.colorAt(_middle + 38, _middle), _face.toARGB32());
  });

  testWidgets('should_have_another_edge_when_it_is_inside_a_pile', (
    tester,
  ) async {
    // Arrange
    const finish = CellFinish(edgeWidth: 0.2, stackedEdgeWidth: 0.02);

    // Act
    final outside = await _painted(tester, finish);
    final inside = await _painted(tester, finish, inside: true);

    // Assert
    expect(outside.colorAt(_middle + 37, _middle), _edge.toARGB32());
    expect(inside.colorAt(_middle + 37, _middle), _face.toARGB32());
  });

  testWidgets('should_cut_the_corners_when_they_are_round', (tester) async {
    // Arrange
    const finish = CellFinish(edgeWidth: 0.06, cornerRadius: 0.5);

    // Act
    final sharp = await _painted(tester, _plain);
    final round = await _painted(tester, finish);

    // Assert
    expect(sharp.isDrawn(_middle, _middle - 46), isTrue);
    expect(round.isDrawn(_middle, _middle - 46), isFalse);
    expect(round.isDrawn(_middle, _middle - 40), isTrue);
    expect(round.isDrawn(_middle + 39, _middle), isTrue);
  });

  testWidgets('should_have_the_same_uneven_edge_when_it_is_rough', (
    tester,
  ) async {
    // Arrange
    const finish = CellFinish(edgeWidth: 0.06, roughness: 0.05);

    // Act
    final even = await _painted(tester, _plain);
    final first = await _painted(tester, finish);
    final second = await _painted(tester, finish);

    // Assert
    expect(first.sameAs(even), isFalse);
    expect(first.sameAs(second), isTrue);
  });

  testWidgets('should_draw_below_when_it_has_a_shadow', (tester) async {
    // Arrange
    const finish = CellFinish(
      edgeWidth: 0.06,
      shadows: [
        Shadow(color: Color(0x80000000), offset: Offset(0, 0.2), blurRadius: 0),
      ],
    );

    // Act
    final pixels = await _painted(tester, finish);

    // Assert
    expect(pixels.isDrawn(_middle, _middle + 54), isTrue);
    expect(pixels.isDrawn(_middle, _middle - 54), isFalse);
  });

  testWidgets('should_shine_around_it_when_the_edge_glows', (tester) async {
    // Arrange
    const finish = CellFinish(edgeWidth: 0.06, glow: 0.4);

    // Act
    final pixels = await _painted(tester, finish);

    // Assert
    expect(pixels.isDrawn(_middle + 48, _middle), isTrue);
    expect(pixels.isDrawn(_middle - 48, _middle), isTrue);
  });

  testWidgets('should_not_shine_when_it_is_inside_a_pile', (tester) async {
    // Arrange
    const finish = CellFinish(
      edgeWidth: 0.06,
      glow: 0.4,
      shadows: [
        Shadow(color: Color(0x80000000), offset: Offset(0, 0.2), blurRadius: 1),
      ],
      relief: CellRelief(
        depth: 0.2,
        top: Tint(Colors.white, 0.5),
        bottom: Tint(Colors.black, 0.5),
      ),
    );

    // Act
    final plain = await _painted(tester, _plain, inside: true);
    final pixels = await _painted(tester, finish, inside: true);

    // Assert
    expect(pixels.sameAs(plain), isTrue);
  });

  testWidgets('should_be_lit_above_and_dark_below_when_it_has_relief', (
    tester,
  ) async {
    // Arrange
    const finish = CellFinish(
      edgeWidth: 0.06,
      relief: CellRelief(
        depth: 0.2,
        top: Tint(Colors.white, 1),
        bottom: Tint(Colors.black, 1),
      ),
    );

    // Act
    final pixels = await _painted(tester, finish);

    // Assert
    expect(pixels.colorAt(_middle, _middle - 41), 0xFFFFFFFF);
    expect(pixels.colorAt(_middle, _middle), _face.toARGB32());
    expect(pixels.colorAt(_middle, _middle + 41), 0xFF000000);
  });

  testWidgets('should_stay_inside_the_hexagon_when_it_is_glossy', (
    tester,
  ) async {
    // Arrange
    const finish = CellFinish(
      edgeWidth: 0,
      gloss: [
        GlossSpot(
          center: Offset(0, -0.5),
          radiusX: 2,
          radiusY: 0.1,
          color: Color(0xFFFFFFFF),
        ),
      ],
    );

    // Act
    final pixels = await _painted(tester, finish);

    // Assert
    expect(pixels.colorAt(_middle, _middle - 25), 0xFFFFFFFF);
    expect(pixels.isDrawn(_middle + 60, _middle - 25), isFalse);
  });

  group('what is drawn around it', () {
    test('should_be_plain_when_there_is_only_an_edge', () {
      // Arrange
      const glowing = CellFinish(edgeWidth: 0.06, glow: 0.1);

      // Act
      final plain = [_plain.isPlain, glowing.isPlain];

      // Assert
      expect(plain, [true, false]);
    });

    test('should_reach_further_when_something_is_blurred', () {
      // Arrange
      const glowing = CellFinish(edgeWidth: 0.06, glow: 0.2);
      const shadowed = CellFinish(
        edgeWidth: 0.06,
        shadows: [Shadow(offset: Offset(0, 0.1), blurRadius: 0.2)],
      );

      // Act
      final reach = [_plain.reach, glowing.reach, shadowed.reach];

      // Assert
      expect(reach[0], 1);
      expect(reach[1], moreOrLessEquals(1.3));
      expect(reach[2], moreOrLessEquals(1.4));
    });
  });
}
