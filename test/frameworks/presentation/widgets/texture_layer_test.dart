import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/app/hexablock_app.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/alert_layer.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/texture_layer.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/theme/hexa_themes.dart';
import 'package:hexablock_app/frameworks/theme/surface_texture.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/paint_to_pixels.dart';

void main() {
  const red = Color(0xFFFF0000);

  /// One line every 10 pixels.
  final gridTheme = HexaTheme.dark.copyWith(
    texture: const SurfaceTexture(
      tileSize: 10,
      lines: [TextureLines(color: red, step: 10, horizontal: true)],
    ),
  );

  Future<void> pumpApp(
    WidgetTester tester,
    HexaTheme theme, {
    Widget home = const Scaffold(),
  }) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(HexaBlockApp(theme: theme, home: home));
    await tester.pumpAndSettle();
  }

  Finder texture() => find.byKey(TextureLayer.textureKey);

  CustomPainter painterOf(WidgetTester tester) =>
      tester.widget<CustomPaint>(texture()).painter!;

  testWidgets('should_lay_nothing_over_the_app_when_the_theme_is_plain', (
    tester,
  ) async {
    // Arrange
    const theme = HexaTheme.dark;

    // Act
    await pumpApp(tester, theme);

    // Assert
    expect(texture(), findsNothing);
  });

  testWidgets('should_cover_the_screen_when_the_theme_has_a_texture', (
    tester,
  ) async {
    // Arrange

    // Act
    await pumpApp(tester, gridTheme);

    // Assert
    expect(tester.getSize(texture()), tester.getSize(find.byType(Scaffold)));
  });

  testWidgets('should_repeat_the_tile_when_the_screen_is_larger', (
    tester,
  ) async {
    // Arrange
    await pumpApp(tester, gridTheme);

    // Act
    final pixels = await paintToPixels(
      tester,
      painterOf(tester),
      const Size(35, 35),
    );

    // Assert
    expect(
      [
        for (var y = 0; y < 35; y++)
          if (pixels.isDrawn(5, y)) y,
      ],
      [0, 10, 20, 30],
    );
  });

  testWidgets('should_draw_the_same_marks_when_it_is_painted_again', (
    tester,
  ) async {
    // Arrange
    final paper = hexaThemeOf('paper');
    await pumpApp(tester, paper);
    const size = Size(200, 200);

    // Act
    final first = await paintToPixels(tester, painterOf(tester), size);
    final second = await paintToPixels(tester, painterOf(tester), size);

    // Assert
    expect(first.sameAs(second), isTrue);
    expect(first.list.any((value) => value != 0), isTrue);
  });

  testWidgets('should_let_touches_through_when_there_is_a_texture', (
    tester,
  ) async {
    // Arrange
    var taps = 0;
    await pumpApp(
      tester,
      gridTheme,
      home: Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => taps++,
            child: const Text('Play'),
          ),
        ),
      ),
    );

    // Act
    await tester.tap(find.text('Play'));

    // Assert
    expect(taps, 1);
  });

  testWidgets('should_ask_for_no_frames_when_there_is_a_texture', (
    tester,
  ) async {
    // Arrange
    await pumpApp(tester, gridTheme);

    // Act
    final waiting = tester.binding.hasScheduledFrame;

    // Assert
    expect(waiting, isFalse);
  });

  testWidgets('should_stay_under_the_alert_card_when_one_is_shown', (
    tester,
  ) async {
    // Arrange
    await pumpApp(tester, gridTheme);
    final card = find.byKey(AlertLayer.cardKey);

    // Act
    AlertLayer.of(tester.element(find.byType(Scaffold))).show('Careful');
    await tester.pump();

    // Assert
    final layers = tester.widgetList(
      find.byWidgetPredicate(
        (widget) =>
            widget.key == TextureLayer.textureKey ||
            widget.key == AlertLayer.cardKey,
      ),
    );
    expect(layers.map((widget) => widget.key), [
      TextureLayer.textureKey,
      AlertLayer.cardKey,
    ]);
    expect(
      find.descendant(of: find.byType(TextureLayer), matching: card),
      findsNothing,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('should_keep_the_screen_when_the_theme_changes', (tester) async {
    // Arrange
    const home = Scaffold(body: TextField());
    await pumpApp(tester, HexaTheme.dark, home: home);
    await tester.enterText(find.byType(TextField), 'half a word');

    // Act
    await pumpApp(tester, gridTheme, home: home);

    // Assert
    expect(find.text('half a word'), findsOneWidget);
    expect(texture(), findsOneWidget);
  });

  for (final theme in hexaThemes) {
    testWidgets('should_show_the_status_icons_when_theme_is_${theme.id}', (
      tester,
    ) async {
      // Arrange

      // Act
      await pumpApp(tester, theme);

      // Assert
      final style = SystemChrome.latestStyle!;
      expect(style.statusBarIconBrightness, isNot(theme.brightness));
      expect(style.statusBarBrightness, theme.brightness);
    });
  }
}
