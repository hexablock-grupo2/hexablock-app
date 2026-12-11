import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/app/hexablock_app.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:hexablock_app/frameworks/theme/cell_finish.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/theme/surface_texture.dart';
import 'package:material_ui/material_ui.dart';

/// One kind of cell is drawn from a picture; there is no texture.
HexaTheme _pictureTheme() => HexaTheme.dark.copyWith(
  cellFinish: const CellFinish(edgeWidth: 0.05, cornerRadius: 0.3),
);

/// The texture is a picture; the cells are not.
HexaTheme _textureTheme() => HexaTheme.dark.copyWith(
  texture: const SurfaceTexture(
    tileSize: 10,
    lines: [TextureLines(color: Color(0xFFFF0000), step: 10, horizontal: true)],
  ),
);

/// The pictures made while a test runs, in order.
List<ui.Image> _watchPictures() {
  final made = <ui.Image>[];
  ui.Image.onCreate = made.add;
  addTearDown(() => ui.Image.onCreate = null);
  return made;
}

Future<void> _showBoard(WidgetTester tester, HexaTheme theme) async {
  await tester.pumpWidget(
    HexaBlockApp(
      theme: theme,
      home: Scaffold(
        // Its own layer, as the board of a game has.
        body: RepaintBoundary(
          child: CustomPaint(
            size: const Size(200, 200),
            painter: HexBoardPainter(
              board: const BoardView([
                CellView(q: 0, r: 0, color: Optional.of('red')),
              ]),
              theme: theme,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Hides the app and shows it again.
void _leaveAndComeBack(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  for (final (name, theme) in [
    ('board', _pictureTheme()),
    ('texture', _textureTheme()),
  ]) {
    testWidgets('should_draw_a_new_${name}_when_the_app_comes_back', (
      tester,
    ) async {
      // Arrange
      final made = _watchPictures();
      await _showBoard(tester, theme);
      final old = [...made];

      // Act
      _leaveAndComeBack(tester);
      await tester.pump();

      // Assert
      expect(old, isNotEmpty);
      expect(old.map((picture) => picture.debugDisposed), everyElement(isTrue));
      expect(made.length, greaterThan(old.length));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('should_ask_for_one_frame_when_the_app_comes_back', (
    tester,
  ) async {
    // Arrange
    await _showBoard(tester, _pictureTheme());
    _leaveAndComeBack(tester);
    final before = tester.binding.hasScheduledFrame;

    // Act
    await tester.pump();

    // Assert
    expect(before, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('should_free_the_pictures_when_memory_is_short', (tester) async {
    // Arrange
    final made = _watchPictures();
    await _showBoard(tester, _pictureTheme());

    // Act
    tester.binding.handleMemoryPressure();

    // Assert
    expect(made, isNotEmpty);
    expect(made.map((picture) => picture.debugDisposed), everyElement(isTrue));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('should_draw_the_board_again_when_memory_was_short', (
    tester,
  ) async {
    // Arrange
    final made = _watchPictures();
    await _showBoard(tester, _pictureTheme());
    tester.binding.handleMemoryPressure();
    final old = made.length;

    // Act
    tester.renderObject(find.byType(CustomPaint).last).markNeedsPaint();
    await tester.pump();

    // Assert
    expect(made.length, greaterThan(old));
    expect(tester.takeException(), isNull);
  });

  testWidgets('should_stop_listening_when_the_app_closes', (tester) async {
    // Arrange
    await _showBoard(tester, _pictureTheme());
    await tester.pumpWidget(const SizedBox());

    // Act
    _leaveAndComeBack(tester);
    await tester.pump();

    // Assert
    expect(tester.takeException(), isNull);
  });
}
