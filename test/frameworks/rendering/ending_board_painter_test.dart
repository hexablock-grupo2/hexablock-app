import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/rendering/confetti_painter.dart';
import 'package:hexablock_app/frameworks/rendering/ending_board_painter.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/paint_to_pixels.dart';

const Size _box = Size(200, 200);

/// Two pieces, one over the other, and an empty cell. The labels are blank,
/// so no mark covers the middle of a piece.
const _board = BoardView([
  CellView(q: 0, r: 0, color: Optional.of('red'), label: Optional.of(' ')),
  CellView(q: 0, r: 1, color: Optional.of('red'), label: Optional.of(' ')),
  CellView(q: 1, r: 0),
]);

HexLayout get _layout => HexBoardPainter.layoutFor(_board, _box);

Future<RenderedPixels> _painted(
  WidgetTester tester, {
  required bool won,
  required int ms,
  bool lessMotion = false,
}) => paintToPixels(
  tester,
  EndingBoardPainter(
    board: _board,
    ending: BoardEnding(
      won: won,
      time: AlwaysStoppedAnimation(Duration(milliseconds: ms)),
    ),
    theme: HexaTheme.dark,
    layout: _layout,
    lessMotion: lessMotion,
  ),
  _box,
);

Future<RenderedPixels> _atRest(WidgetTester tester) => paintToPixels(
  tester,
  HexBoardPainter(board: _board, theme: HexaTheme.dark),
  _box,
);

/// The colour in the middle of a cell.
int _colorOf(RenderedPixels pixels, int q, int r) {
  final center = _layout.centerOf(q, r);
  return pixels.colorAt(center.dx.round(), center.dy.round());
}

void main() {
  final red = HexaTheme.dark.pieceColors['red']!.toARGB32();
  final grey = HexaTheme.dark.lostCell.toARGB32();
  final empty = HexaTheme.dark.emptyCell.toARGB32();

  for (final won in [true, false]) {
    testWidgets('should_look_as_always_when_the_moment_starts_won_$won', (
      tester,
    ) async {
      // Arrange
      final still = await _atRest(tester);

      // Act
      final pixels = await _painted(tester, won: won, ms: 0);

      // Assert
      expect(pixels.sameAs(still), isTrue);
    });
  }

  testWidgets('should_turn_grey_from_the_top_down_when_the_game_is_lost', (
    tester,
  ) async {
    // Arrange

    // Act
    final pixels = await _painted(tester, won: false, ms: 360);

    // Assert
    expect(_colorOf(pixels, 0, 0), grey);
    expect(_colorOf(pixels, 0, 1), isNot(grey));
    expect(_colorOf(pixels, 0, 1), isNot(red));
    expect(_colorOf(pixels, 1, 0), empty);
  });

  testWidgets('should_stay_grey_when_the_moment_is_over', (tester) async {
    // Arrange

    // Act
    final pixels = await _painted(tester, won: false, ms: 1500);

    // Assert
    expect(_colorOf(pixels, 0, 0), grey);
    expect(_colorOf(pixels, 0, 1), grey);
  });

  testWidgets('should_still_turn_grey_when_animations_are_removed', (
    tester,
  ) async {
    // Arrange

    // Act
    final pixels = await _painted(
      tester,
      won: false,
      ms: 1500,
      lessMotion: true,
    );

    // Assert
    expect(_colorOf(pixels, 0, 0), grey);
  });

  for (final (name, ms, lessMotion, moves) in [
    ('grow_when_the_wave_passes', 140, false, true),
    ('be_at_rest_when_the_wave_is_over', 1500, false, false),
    ('not_grow_when_animations_are_removed', 140, true, false),
  ]) {
    testWidgets('should_$name', (tester) async {
      // Arrange
      final still = await _atRest(tester);

      // Act
      final pixels = await _painted(
        tester,
        won: true,
        ms: ms,
        lessMotion: lessMotion,
      );

      // Assert
      expect(pixels.sameAs(still), !moves);
    });
  }

  for (final (name, ms, falls) in [
    ('fall_when_the_moment_is_young', 600, true),
    ('be_gone_when_its_time_is_over', 1300, false),
  ]) {
    testWidgets('should_have_the_confetti_$name', (tester) async {
      // Arrange
      final painter = ConfettiPainter(
        elapsed: Duration(milliseconds: ms),
        colors: HexaTheme.dark.pieceColors.values.toList(),
      );

      // Act
      final pixels = await paintToPixels(tester, painter, _box);

      // Assert
      expect(pixels.marginIsEmpty(100), !falls);
    });
  }
}
