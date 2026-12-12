import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/presentation/welcome/welcome_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_screen.dart';

void main() {
  testWidgets('should_show_title_subtitle_and_start_button_when_opened', (
    tester,
  ) async {
    // Arrange
    var started = 0;

    // Act
    await pumpScreen(tester, WelcomeScreen(onStart: () => started++));

    // Assert
    expect(find.text('HexaBlock Suite'), findsOneWidget);
    expect(
      find.text('Four hexagonal puzzle games, one unified board.'),
      findsOneWidget,
    );
    expect(find.text('Start playing'), findsOneWidget);

    await tester.tap(find.text('Start playing'));
    expect(started, 1);
  });

  testWidgets('should_show_spanish_texts_when_the_language_is_spanish', (
    tester,
  ) async {
    // Arrange / Act
    await pumpScreen(
      tester,
      WelcomeScreen(onStart: () {}),
      locale: const Locale('es'),
    );

    // Assert
    expect(
      find.text('Cuatro juegos de puzles hexagonales en un mismo tablero.'),
      findsOneWidget,
    );
    expect(find.text('Entrar a jugar'), findsOneWidget);
  });

  testWidgets('should_not_overflow_when_text_is_large_on_small_screen', (
    tester,
  ) async {
    // Arrange / Act
    await pumpScreen(
      tester,
      WelcomeScreen(onStart: () {}),
      locale: const Locale('es'),
      textScale: 2.0,
    );

    // Assert
    expect(tester.takeException(), isNull);
  });

  testWidgets('should_meet_touch_target_guidelines_when_shown', (tester) async {
    // Arrange
    final semantics = tester.ensureSemantics();

    // Act
    await pumpScreen(tester, WelcomeScreen(onStart: () {}));

    // Assert
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });
}
