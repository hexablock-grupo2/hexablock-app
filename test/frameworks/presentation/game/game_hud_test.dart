import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/app/hexablock_app.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_hud.dart';
import 'package:hexablock_app/frameworks/theme/hexa_themes.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/game_fakes.dart';

void main() {
  for (final theme in hexaThemes) {
    testWidgets('should_use_the_text_colour_when_the_theme_is_${theme.id}', (
      tester,
    ) async {
      // Arrange
      final hud = Scaffold(
        body: GameHud(
          state: buildState(score: 321),
          now: () => DateTime(2026, 12, 12),
        ),
      );

      // Act
      await tester.pumpWidget(HexaBlockApp(theme: theme, home: hud));
      await tester.pumpAndSettle();

      // Assert
      expect(tester.widget<Text>(find.text('321')).style!.color, theme.text);
    });
  }
}
