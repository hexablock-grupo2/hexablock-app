import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/rendering/cell_painter.dart';
import 'package:hexablock_app/frameworks/theme/cell_finish.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/theme/hexa_themes.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/contrast.dart';
import '../../support/paint_to_pixels.dart';

const Size _box = Size(96, 96);
const double _cell = 24;
const int _middle = 48;

/// One of each colour a piece can have.
const List<String> _tokens = [
  'red',
  'orange',
  'yellow',
  'green',
  'blue',
  'purple',
  'piece-6',
  'piece-7',
];

/// A cell whose label is blank, so it has no mark.
CellView _blank(String token) => CellView(
  q: 0,
  r: 0,
  color: Optional.of(token),
  label: const Optional.of(' '),
);

/// Paints one cell in the middle of the box.
class _OneCell extends CustomPainter {
  const _OneCell(this.theme, this.cell, this.pose);

  final HexaTheme theme;
  final CellView cell;
  final CellPose pose;

  @override
  void paint(Canvas canvas, Size size) => CellPainter(theme).paint(
    canvas,
    cell,
    center: size.center(Offset.zero),
    size: _cell,
    pose: pose,
  );

  @override
  bool shouldRepaint(_OneCell oldDelegate) => true;
}

Future<RenderedPixels> _painted(
  WidgetTester tester,
  HexaTheme theme,
  CellView cell, [
  CellPose pose = CellPose.still,
]) => paintToPixels(tester, _OneCell(theme, cell, pose), _box);

/// Where [marked] has a mark that can be seen: the pixels that stand out from
/// the same cell without it.
Set<(int, int)> _markOf(RenderedPixels marked, RenderedPixels plain) => {
  for (var y = 0; y < marked.height; y++)
    for (var x = 0; x < marked.width; x++)
      if (contrast(Color(marked.colorAt(x, y)), Color(plain.colorAt(x, y))) >=
          2.5)
        (x, y),
};

/// How far apart two colours are in the channel where they differ most, from
/// 0 to 255.
double _distance(Color a, Color b) =>
    255 *
    [
      (a.r - b.r).abs(),
      (a.g - b.g).abs(),
      (a.b - b.b).abs(),
    ].reduce((x, y) => x > y ? x : y);

void main() {
  for (final theme in hexaThemes) {
    group('theme ${theme.id}', () {
      testWidgets('should_show_a_mark_of_its_own_when_the_colour_differs', (
        tester,
      ) async {
        // Arrange
        final marks = <Set<(int, int)>>[];

        // Act
        for (final token in _tokens) {
          marks.add(
            _markOf(
              await _painted(
                tester,
                theme,
                CellView(q: 0, r: 0, color: Optional.of(token)),
              ),
              await _painted(tester, theme, _blank(token)),
            ),
          );
        }

        // Assert
        for (final (index, mark) in marks.indexed) {
          expect(mark.length, greaterThan(40), reason: _tokens[index]);
          for (final other in marks.skip(index + 1)) {
            final different =
                mark.difference(other).length + other.difference(mark).length;
            expect(different, greaterThan(10), reason: _tokens[index]);
          }
        }
      });

      testWidgets('should_show_the_number_when_the_cell_has_one', (
        tester,
      ) async {
        // Arrange
        const number = CellView(
          q: 0,
          r: 0,
          color: Optional.of('tile-16'),
          label: Optional.of('16'),
        );
        final plain = await _painted(tester, theme, _blank('tile-16'));

        // Act
        final pixels = await _painted(tester, theme, number);

        // Assert
        expect(_markOf(pixels, plain).length, greaterThan(40));
      });

      testWidgets('should_look_lost_when_the_game_is_lost', (tester) async {
        // Arrange
        const lost = CellPose(lost: 1);

        // Act
        final pixels = await _painted(tester, theme, _blank('blue'), lost);

        // Assert
        final middle = Color(pixels.colorAt(_middle, _middle));
        expect(_distance(middle, theme.lostCell), lessThan(25));
      });

      testWidgets('should_keep_its_mark_when_the_game_is_lost', (tester) async {
        // Arrange
        const lost = CellPose(lost: 1);
        final plain = await _painted(tester, theme, _blank('blue'), lost);

        // Act
        final marked = await _painted(
          tester,
          theme,
          const CellView(q: 0, r: 0, color: Optional.of('blue')),
          lost,
        );

        // Assert
        expect(marked.sameAs(plain), isFalse);
      });

      testWidgets('should_be_white_when_the_cell_flashes', (tester) async {
        // Arrange
        const white = CellPose(flash: 1);

        // Act
        final pixels = await _painted(tester, theme, _blank('blue'), white);

        // Assert
        final middle = Color(pixels.colorAt(_middle, _middle));
        expect(_distance(middle, Colors.white), lessThan(25));
      });

      testWidgets('should_be_half_white_when_the_flash_is_half_done', (
        tester,
      ) async {
        // Arrange
        const half = CellPose(flash: 0.5);
        final own = await _painted(tester, theme, _blank('blue'));

        // Act
        final pixels = await _painted(tester, theme, _blank('blue'), half);

        // Assert
        final middle = Color(pixels.colorAt(_middle, _middle));
        final between = Color.lerp(
          Color(own.colorAt(_middle, _middle)),
          Colors.white,
          0.5,
        )!;
        expect(_distance(middle, between), lessThan(25));
      });

      testWidgets('should_be_see_through_when_the_cell_fades', (tester) async {
        // Arrange
        const half = CellPose(opacity: 0.5);

        // Act
        final pixels = await _painted(tester, theme, _blank('blue'), half);

        // Assert
        final middle = Color(pixels.colorAt(_middle, _middle));
        expect(middle.a * 255, closeTo(128, 2));
      });

      testWidgets('should_draw_no_new_picture_when_the_cell_is_seen_again', (
        tester,
      ) async {
        // Arrange
        const cell = CellView(q: 0, r: 0, layers: ['red', 'blue', 'green']);
        await _painted(tester, theme, cell);
        var made = 0;
        ui.Image.onCreate = (_) => made++;
        addTearDown(() => ui.Image.onCreate = null);

        // Act
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        for (final scale in [1.0, 1.1, 1.2]) {
          _OneCell(theme, cell, CellPose(scale: scale)).paint(canvas, _box);
        }
        recorder.endRecording().dispose();

        // Assert
        expect(made, 0);
      });
    });
  }

  testWidgets('should_draw_the_new_colours_when_the_theme_changes', (
    tester,
  ) async {
    // Arrange
    const cell = CellView(q: 0, r: 0, color: Optional.of('red'));
    final glossy = HexaTheme.dark.copyWith(
      cellFinish: const CellFinish(edgeWidth: 0.05, cornerRadius: 0.3),
    );
    final other = glossy.copyWith(
      pieceColors: const {'red': Color(0xFF00FF00)},
    );
    await _painted(tester, glossy, cell);

    // Act
    final pixels = await _painted(tester, other, cell);

    // Assert
    expect(pixels.colorAt(_middle + 14, _middle), 0xFF00FF00);
  });

  testWidgets('should_be_made_of_whole_blocks_when_the_finish_has_blocks', (
    tester,
  ) async {
    // Arrange
    const blocks = 12;
    const side = _cell ~/ blocks;
    final theme = HexaTheme.dark.copyWith(
      cellFinish: const CellFinish(edgeWidth: 0.09, pixelBlocks: blocks),
    );

    // Act
    final pixels = await _painted(tester, theme, _blank('red'));

    // Assert
    final broken = [
      for (var y = 0; y < pixels.height; y++)
        for (var x = 0; x < pixels.width; x++)
          if (pixels.colorAt(x, y) !=
              pixels.colorAt(x - x % side, y - y % side))
            (x, y),
    ];
    expect(pixels.isDrawn(_middle, _middle), isTrue);
    expect(broken, isEmpty);
  });
}
