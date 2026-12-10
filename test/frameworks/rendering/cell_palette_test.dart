import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/rendering/cell_palette.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';

void main() {
  final palette = CellPalette(HexaTheme.dark);

  test('should_use_theme_colour_when_token_is_a_named_colour', () {
    // Arrange
    const token = 'red';

    // Act
    final color = palette.colorFor(token);

    // Assert
    expect(color, HexaTheme.dark.pieceColors['red']);
  });

  test('should_use_empty_cell_colour_when_there_is_no_token', () {
    // Arrange
    const String? token = null;

    // Act
    final color = palette.colorFor(token);

    // Assert
    expect(color, HexaTheme.dark.emptyCell);
  });

  test(
    'should_give_each_power_of_two_its_own_colour_when_tokens_are_tiles',
    () {
      // Arrange
      final tokens = [for (var n = 1; n <= 11; n++) 'tile-${1 << n}'];

      // Act
      final colors = {for (final token in tokens) palette.colorFor(token)};

      // Assert
      expect(colors, hasLength(tokens.length));
    },
  );

  test('should_repeat_the_scale_when_piece_numbers_run_past_it', () {
    // Arrange
    const first = 'piece-1';
    const wrapped = 'piece-9';

    // Act
    final firstColor = palette.colorFor(first);
    final wrappedColor = palette.colorFor(wrapped);

    // Assert
    expect(wrappedColor, firstColor);
  });

  test('should_use_different_colours_when_piece_numbers_are_consecutive', () {
    // Arrange
    final tokens = [for (var n = 1; n <= 8; n++) 'piece-$n'];

    // Act
    final colors = {for (final token in tokens) palette.colorFor(token)};

    // Assert
    expect(colors, hasLength(8));
  });

  test('should_use_empty_cell_colour_when_token_has_no_number', () {
    // Arrange
    const token = 'unknown';

    // Act
    final color = palette.colorFor(token);

    // Assert
    expect(color, HexaTheme.dark.emptyCell);
  });
}
