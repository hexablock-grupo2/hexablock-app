import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/rendering/cell_images.dart';
import 'package:hexablock_app/frameworks/rendering/cell_painter.dart';
import 'package:hexablock_app/frameworks/rendering/hexagon_painter.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/paint_to_pixels.dart';

const Size _box = Size(240, 240);
const double _cell = 60;

const Color _ink = Color(0xFF1B1D33);
const Color _emptyFill = Color(0xFF2E3150);
const Color _emptyEdge = Color(0xFF7479AD);

const Map<String, Color> _pieces = {
  'red': Color(0xFFFF5C7A),
  'orange': Color(0xFFFFB547),
  'yellow': Color(0xFFFFE066),
  'green': Color(0xFF3DDC97),
  'blue': Color(0xFF4AA8FF),
  'purple': Color(0xFFB36BFF),
  'piece-6': Color(0xFFFF8FD6),
  'piece-7': Color(0xFF2EE6D6),
};

const Map<int, Color> _tiles = {
  2: Color(0xFF9AD1FF),
  4: Color(0xFF6FB8FF),
  8: Color(0xFFFFB547),
  16: Color(0xFFFF8A47),
  32: Color(0xFFFF5C7A),
  64: Color(0xFFE23E6B),
  128: Color(0xFFFFE066),
  256: Color(0xFFF7D13A),
  512: Color(0xFF3DDC97),
  1024: Color(0xFF2FBF86),
  2048: Color(0xFFB36BFF),
};

/// A painter that only runs [draw], around the middle of the box.
class _Drawing extends CustomPainter {
  const _Drawing(this.draw);

  final void Function(Canvas canvas) draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    draw(canvas);
  }

  @override
  bool shouldRepaint(_Drawing oldDelegate) => true;
}

void _drawFacetedHex(
  Canvas canvas,
  Color color,
  Color edge, {
  bool empty = false,
  bool inside = false,
  double flash = 0,
  double opacity = 1,
}) {
  final finish = empty
      ? HexaTheme.dark.emptyCellFinish
      : HexaTheme.dark.cellFinish;
  void drawLayer(bool white, double layerOpacity) => CellImages.draw(
    canvas,
    theme: HexaTheme.dark,
    kind: (
      #expectedCell,
      color.toARGB32(),
      edge.toARGB32(),
      empty,
      inside,
      white,
    ),
    size: _cell,
    reach: inside ? 1 : finish.reach,
    blocks: finish.pixelBlocks,
    opacity: layerOpacity * opacity,
    paint: (canvas, size) => HexagonPainter(finish).paint(
      canvas,
      size,
      face: white ? Colors.white : color,
      edge: edge,
      inside: inside,
    ),
  );
  drawLayer(false, 1);
  if (flash > 0) {
    drawLayer(true, flash);
  }
}

void _drawCleanPiece(
  Canvas canvas,
  String token, {
  bool inside = false,
  double flash = 0,
  double opacity = 1,
}) {
  final color = _pieces[token]!;
  _drawFacetedHex(
    canvas,
    color,
    Color.lerp(color, Colors.white, 0.35)!,
    inside: inside,
    flash: flash,
    opacity: opacity,
  );
}

void _drawTile(Canvas canvas, int value) {
  final color = _tiles[value]!;
  _drawFacetedHex(canvas, color, Color.lerp(color, Colors.white, 0.35)!);
  final text = '$value';
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: _ink,
        fontSize: _cell * (text.length > 2 ? 0.5 : 0.7),
        fontWeight: FontWeight.w800,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter
    ..paint(canvas, Offset(-painter.width / 2, -painter.height / 2))
    ..dispose();
}

Future<RenderedPixels> _paintedCell(
  WidgetTester tester,
  CellView cell, [
  CellPose pose = CellPose.still,
]) => paintToPixels(
  tester,
  _Drawing(
    (canvas) =>
        CellPainter(HexaTheme.dark)
            .paint(canvas, cell, center: Offset.zero, size: _cell, pose: pose),
  ),
  _box,
);

Future<RenderedPixels> _expected(
  WidgetTester tester,
  void Function(Canvas canvas) draw,
) => paintToPixels(tester, _Drawing(draw), _box);

void main() {
  testWidgets('should_draw_clean_empty_cell_when_theme_is_the_default', (
    tester,
  ) async {
    // Arrange
    final expected = await _expected(
      tester,
      (canvas) => _drawFacetedHex(canvas, _emptyFill, _emptyEdge, empty: true),
    );

    // Act
    final drawn = await _paintedCell(tester, const CellView(q: 0, r: 0));

    // Assert
    expect(drawn.sameAs(expected), isTrue);
  });

  for (final token in _pieces.keys) {
    testWidgets(
      'should_draw_clean_${token}_piece_without_central_mark_when_default',
      (tester) async {
        // Arrange
        final expected = await _expected(
          tester,
          (canvas) => _drawCleanPiece(canvas, token),
        );

        // Act
        final drawn = await _paintedCell(
          tester,
          CellView(q: 0, r: 0, color: Optional.of(token)),
        );

        // Assert
        expect(drawn.sameAs(expected), isTrue);
      },
    );
  }

  for (final value in _tiles.keys) {
    testWidgets('should_draw_tile_$value when_theme_is_the_default', (
      tester,
    ) async {
      // Arrange
      final expected = await _expected(
        tester,
        (canvas) => _drawTile(canvas, value),
      );

      // Act
      final drawn = await _paintedCell(
        tester,
        CellView(
          q: 0,
          r: 0,
          color: Optional.of('tile-$value'),
          label: Optional.of('$value'),
        ),
      );

      // Assert
      expect(drawn.sameAs(expected), isTrue);
    });
  }

  testWidgets('should_draw_clean_pile_when_theme_is_the_default', (
    tester,
  ) async {
    // Arrange
    const chips = ['red', 'red', 'blue', 'green', 'purple', 'orange', 'yellow'];
    final expected = await _expected(tester, (canvas) {
      for (var i = 0; i < chips.length; i++) {
        canvas
          ..save()
          ..translate(0, -_cell * 0.7 / 6 * i);
        _drawCleanPiece(
          canvas,
          chips[i],
          inside: i > 0 && i < chips.length - 1,
        );
        canvas.restore();
      }
    });

    // Act
    final drawn = await _paintedCell(
      tester,
      const CellView(q: 0, r: 0, layers: chips),
    );

    // Assert
    expect(drawn.sameAs(expected), isTrue);
  });

  testWidgets('should_draw_clean_moving_cell_when_theme_is_the_default', (
    tester,
  ) async {
    // Arrange
    final expected = await _expected(tester, (canvas) {
      canvas
        ..save()
        ..translate(0.25 * _cell, -0.5 * _cell)
        ..scale(1.2);
      _drawCleanPiece(canvas, 'blue', flash: 0.6, opacity: 0.5);
      canvas.restore();
    });

    // Act
    final drawn = await _paintedCell(
      tester,
      const CellView(q: 0, r: 0, color: Optional.of('blue')),
      const CellPose(
        scale: 1.2,
        flash: 0.6,
        opacity: 0.5,
        offset: Offset(0.25, -0.5),
      ),
    );

    // Assert
    expect(drawn.sameAs(expected), isTrue);
  });
}
