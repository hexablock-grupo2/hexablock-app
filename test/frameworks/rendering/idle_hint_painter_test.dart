import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';
import 'package:hexablock_app/frameworks/rendering/idle_hint_painter.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/theme/hexa_themes.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/paint_to_pixels.dart';

const double _cell = 40;
const Size _box = Size(240, 240);
const HexLayout _layout = HexLayout(size: _cell, origin: Offset(120, 120));

/// A board of the middle cell and its six neighbours.
const List<(int, int)> _cells = [
  (0, 0),
  (1, 0),
  (-1, 0),
  (0, 1),
  (0, -1),
  (1, -1),
  (-1, 1),
];

IdleHintPainter _painter({
  List<(int, int)> glow = const [],
  List<int> swipes = const [],
  double opacity = 1,
  double progress = 0.5,
  bool calm = false,
  HexaTheme theme = HexaTheme.dark,
  HexLayout layout = _layout,
}) => IdleHintPainter(
  glow: glow,
  swipes: swipes,
  layout: layout,
  cells: _cells,
  cues: theme.cues,
  opacity: opacity,
  progress: progress,
  calm: calm,
);

Offset _cornerOfGlow(int i) => HexLayout(
  size: _cell * 0.74,
  origin: _layout.centerOf(0, 0),
).cornersOf(0, 0)[i];

bool _drawnAt(RenderedPixels pixels, Offset at) =>
    pixels.isDrawn(at.dx.round(), at.dy.round());

void main() {
  group('IdleHintPainter', () {
    testWidgets('should_draw_a_line_on_the_cell_when_it_glows', (tester) async {
      // Arrange / Act
      final pixels = await paintToPixels(
        tester,
        _painter(glow: const [(0, 0)]),
        _box,
      );

      // Assert
      for (var i = 0; i < 6; i++) {
        expect(_drawnAt(pixels, _cornerOfGlow(i)), isTrue);
      }
    });

    testWidgets('should_stay_inside_the_cell_when_it_glows', (tester) async {
      // Arrange / Act
      final pixels = await paintToPixels(
        tester,
        _painter(glow: const [(0, 0)]),
        _box,
      );

      // Assert: the corners of the cell itself stay clear
      for (var i = 0; i < 6; i++) {
        final out =
            _layout.centerOf(0, 0) +
            (_cornerOfGlow(i) - _layout.centerOf(0, 0)) / 0.74;
        expect(_drawnAt(pixels, out), isFalse);
      }
    });

    testWidgets('should_draw_nothing_when_the_hint_has_faded_out', (
      tester,
    ) async {
      // Arrange / Act
      final pixels = await paintToPixels(
        tester,
        _painter(glow: const [(0, 0)], swipes: const [0, 3], opacity: 0),
        _box,
      );

      // Assert
      expect(pixels.marginIsEmpty(0), isTrue);
      expect([
        for (var i = 0; i < 6; i++) _drawnAt(pixels, _cornerOfGlow(i)),
      ], everyElement(isFalse));
    });

    testWidgets('should_draw_nothing_when_there_is_nothing_to_hint', (
      tester,
    ) async {
      // Arrange / Act
      final pixels = await paintToPixels(tester, _painter(), _box);

      // Assert
      expect(pixels.list.every((byte) => byte == 0), isTrue);
    });

    testWidgets('should_point_outside_the_cells_when_a_swipe_is_hinted', (
      tester,
    ) async {
      // Arrange: east, with room around the board
      const wide = HexLayout(size: _cell, origin: Offset(200, 120));
      final east = wide.centerOf(1, 0);

      // Act
      final pixels = await paintToPixels(
        tester,
        _painter(swipes: const [0], calm: true, layout: wide),
        const Size(400, 240),
      );

      // Assert: one hexagon right of the farthest cell, nothing over the middle
      expect(_drawnAt(pixels, east + const Offset(_cell, 0)), isTrue);
      expect(_drawnAt(pixels, wide.centerOf(0, 0)), isFalse);
      expect(_drawnAt(pixels, east), isFalse);
    });

    testWidgets('should_keep_the_arrows_in_the_canvas_when_there_is_no_room', (
      tester,
    ) async {
      // Arrange: a board that fills the canvas
      const tight = HexLayout(size: 30, origin: Offset(60, 60));

      // Act
      final pixels = await paintToPixels(
        tester,
        _painter(swipes: const [0, 1, 2, 3, 4, 5], layout: tight),
        const Size(120, 120),
        margin: 12,
      );

      // Assert
      expect(pixels.marginIsEmpty(12), isTrue);
    });

    testWidgets(
      'should_not_move_the_arrows_when_the_phone_removes_animations',
      (tester) async {
        // Arrange
        Future<RenderedPixels> at(double progress) => paintToPixels(
          tester,
          _painter(swipes: const [0, 2, 4], progress: progress, calm: true),
          _box,
        );

        // Act
        final early = await at(0.1);
        final pushed = await at(0.3);

        // Assert
        expect(early.sameAs(pushed), isTrue);
      },
    );

    testWidgets('should_push_the_arrows_when_animations_are_on', (
      tester,
    ) async {
      // Arrange
      Future<RenderedPixels> at(double progress) => paintToPixels(
        tester,
        _painter(swipes: const [0, 2, 4], progress: progress),
        _box,
      );

      // Act
      final early = await at(0.1);
      final pushed = await at(0.3);

      // Assert
      expect(early.sameAs(pushed), isFalse);
    });

    for (final theme in [HexaTheme.dark, ...hexaThemes]) {
      testWidgets('should_tell_the_hint_from_the_fits_outline_in_${theme.id}', (
        tester,
      ) async {
        // Arrange
        final hint = theme.cues.hint;
        final fits = theme.cues.fits;

        // Act
        final apart = math.sqrt(
          math.pow((hint.r - fits.r) * 255, 2) +
              math.pow((hint.g - fits.g) * 255, 2) +
              math.pow((hint.b - fits.b) * 255, 2),
        );

        // Assert
        expect(apart, greaterThan(120));
      });
    }
  });
}
