import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('should_return_piece_colour_when_token_is_known', () {
    // Arrange
    const tokens = HexaTheme.dark;

    // Act
    final color = tokens.colorFor('blue');

    // Assert
    expect(color, tokens.pieceColors['blue']);
  });

  test('should_return_empty_cell_colour_when_token_is_unknown_or_missing', () {
    // Arrange
    const tokens = HexaTheme.dark;

    // Act
    final unknown = tokens.colorFor('teal');
    final missing = tokens.colorFor(null);

    // Assert
    expect(unknown, tokens.emptyCell);
    expect(missing, tokens.emptyCell);
  });

  test('should_return_target_theme_when_lerp_reaches_the_end', () {
    // Arrange
    const start = HexaTheme.dark;
    final target = HexaTheme.dark.copyWith(
      accent: const Color(0xFF00FF00),
      cardRadius: 32,
    );

    // Act
    final result = start.lerp(target, 1);

    // Assert
    expect(result.accent, target.accent);
    expect(result.cardRadius, 32);
  });

  testWidgets('should_expose_hexa_theme_when_app_uses_hexa_theme_data', (
    tester,
  ) async {
    // Arrange
    HexaTheme? found;
    final app = MaterialApp(
      theme: buildHexaThemeData(),
      home: Builder(
        builder: (context) {
          found = Theme.of(context).extension<HexaTheme>();
          return const SizedBox.shrink();
        },
      ),
    );

    // Act
    await tester.pumpWidget(app);

    // Assert
    expect(found, HexaTheme.dark);
    expect(
      Theme.of(tester.element(find.byType(SizedBox))).scaffoldBackgroundColor,
      HexaTheme.dark.background,
    );
  });

  testWidgets('should_expose_light_theme_when_built_with_light_tokens', (
    tester,
  ) async {
    // Arrange
    HexaTheme? found;
    final app = MaterialApp(
      theme: buildHexaThemeData(HexaTheme.light, Brightness.light),
      home: Builder(
        builder: (context) {
          found = Theme.of(context).extension<HexaTheme>();
          return const SizedBox.shrink();
        },
      ),
    );

    // Act
    await tester.pumpWidget(app);
    final theme = Theme.of(tester.element(find.byType(SizedBox)));

    // Assert
    expect(found, HexaTheme.light);
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, HexaTheme.light.background);
    expect(theme.colorScheme.onSurface, HexaTheme.light.textPrimary);
    expect(theme.colorScheme.primary, HexaTheme.light.accent);
  });
}
