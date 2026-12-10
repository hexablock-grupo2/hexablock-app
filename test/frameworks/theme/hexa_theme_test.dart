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
    expect(color, const Color(0xFF4AA8FF));
    expect(color, isNot(tokens.emptyCell));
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

  test('should_return_start_theme_when_lerp_is_at_zero', () {
    // Arrange
    const start = HexaTheme.dark;
    final target = HexaTheme.dark.copyWith(
      accent: const Color(0xFF00FF00),
      cardRadius: 32,
    );

    // Act
    final result = start.lerp(target, 0);

    // Assert
    expect(result.accent, start.accent);
    expect(result.cardRadius, start.cardRadius);
  });

  test('should_return_halfway_values_when_lerp_is_at_one_half', () {
    // Arrange
    const start = HexaTheme.dark;
    final target = HexaTheme.dark.copyWith(
      accent: const Color(0xFF00FF00),
      cardRadius: 32,
    );

    // Act
    final result = start.lerp(target, 0.5);

    // Assert
    expect(result.cardRadius, 24);
    expect(result.accent, Color.lerp(start.accent, target.accent, 0.5));
  });

  test('should_keep_start_colour_when_other_theme_lacks_the_piece_key', () {
    // Arrange
    const start = HexaTheme.dark;
    final target = HexaTheme.dark.copyWith(
      pieceColors: const {'red': Color(0xFF000000)},
    );

    // Act
    final result = start.lerp(target, 1);

    // Assert
    expect(result.pieceColors['red'], const Color(0xFF000000));
    expect(result.pieceColors['blue'], start.pieceColors['blue']);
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

  test(
    'should_contrast_the_empty_cell_border_three_to_one_when_theme_is_dark',
    () {
      // Arrange
      const tokens = HexaTheme.dark;

      // Act
      final ratios = [
        _contrast(tokens.emptyCellBorder, tokens.background),
        _contrast(tokens.emptyCellBorder, tokens.emptyCell),
        _contrast(tokens.emptyCellBorder, tokens.surface),
      ];

      // Assert
      expect(ratios, everyElement(greaterThanOrEqualTo(3.0)));
    },
  );
}

/// WCAG contrast ratio of two opaque colours.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}
