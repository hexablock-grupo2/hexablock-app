import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/app/hexablock_app.dart';
import 'package:hexablock_app/frameworks/presentation/game/pause_menu_screen.dart';
import 'package:hexablock_app/frameworks/theme/hexa_themes.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_screen.dart';

Widget _menu({
  VoidCallback? onResume,
  VoidCallback? onRestart,
  VoidCallback? onExit,
  String? hint,
}) => Scaffold(
  body: PauseMenuScreen(
    onResume: onResume ?? () {},
    onRestart: onRestart ?? () {},
    onExit: onExit ?? () {},
    hint: hint,
  ),
);

void main() {
  testWidgets('should_call_resume_when_resume_is_tapped', (tester) async {
    // Arrange
    var calls = 0;
    await pumpScreen(tester, _menu(onResume: () => calls++));

    // Act
    await tester.tap(find.text('Resume'));

    // Assert
    expect(calls, 1);
  });

  testWidgets('should_call_restart_when_restart_is_tapped', (tester) async {
    // Arrange
    var calls = 0;
    await pumpScreen(tester, _menu(onRestart: () => calls++));

    // Act
    await tester.tap(find.text('Restart'));

    // Assert
    expect(calls, 1);
  });

  testWidgets('should_call_exit_when_exit_is_tapped', (tester) async {
    // Arrange
    var calls = 0;
    await pumpScreen(tester, _menu(onExit: () => calls++));

    // Act
    await tester.tap(find.text('Exit to menu'));

    // Assert
    expect(calls, 1);
  });

  testWidgets('should_show_the_hint_when_one_is_given', (tester) async {
    // Arrange
    const hint = 'Slide in 6 directions';

    // Act
    await pumpScreen(tester, _menu(hint: hint));

    // Assert
    expect(find.text(hint), findsOneWidget);
  });

  for (final theme in hexaThemes) {
    testWidgets('should_have_a_readable_title_when_the_theme_is_${theme.id}', (
      tester,
    ) async {
      // Arrange
      final app = HexaBlockApp(
        locale: const Locale('en'),
        theme: theme,
        home: _menu(),
      );

      // Act
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();

      // Assert
      final title = tester.widget<Text>(find.text('PAUSED'));
      expect(title.style!.color, theme.accentText);
    });
  }

  testWidgets('should_show_spanish_texts_when_the_language_is_spanish', (
    tester,
  ) async {
    // Arrange
    const locale = Locale('es');

    // Act
    await pumpScreen(tester, _menu(), locale: locale);

    // Assert
    expect(find.text('PAUSA'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
    expect(find.text('Reiniciar'), findsOneWidget);
    expect(find.text('Salir al menú'), findsOneWidget);
  });

  for (final size in const [Size(360, 640), Size(640, 360)]) {
    for (final scale in const [1.0, 2.0]) {
      final name = '${size.width.toInt()}x${size.height.toInt()}_text_$scale';

      testWidgets('should_reach_every_button_at_$name', (tester) async {
        // Arrange
        var exits = 0;
        await pumpScreen(
          tester,
          _menu(
            onExit: () => exits++,
            hint: 'Slide the tiles in any of the six directions',
          ),
          size: size,
          textScale: scale,
          locale: const Locale('es'),
        );

        // Act
        await tester.ensureVisible(find.text('Salir al menú'));
        await tester.pump();
        await tester.tap(find.text('Salir al menú'));

        // Assert
        expect(exits, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
