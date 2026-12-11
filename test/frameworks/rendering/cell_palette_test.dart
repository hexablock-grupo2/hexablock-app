import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/rendering/cell_palette.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/theme/hexa_themes.dart';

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

  for (final theme in hexaThemes) {
    test('should_use_the_colours_of_the_theme_when_it_is_${theme.id}', () {
      // Arrange
      final palette = CellPalette(theme);

      // Act
      final tiles = {
        for (final token in theme.tileColors.keys)
          token: palette.colorFor(token),
      };
      final extra = [palette.colorFor('piece-6'), palette.colorFor('piece-7')];

      // Assert
      expect(tiles, theme.tileColors);
      expect(extra, theme.extraPieceColors);
    });
  }

  test('should_use_empty_cell_colour_when_token_has_no_number', () {
    // Arrange
    const token = 'unknown';

    // Act
    final color = palette.colorFor(token);

    // Assert
    expect(color, HexaTheme.dark.emptyCell);
  });

  group('marks', () {
    test('should_give_every_named_colour_its_own_mark_when_colours_differ', () {
      // Arrange
      final tokens = HexaTheme.dark.pieceColors.keys;

      // Act
      final marks = [for (final token in tokens) palette.markFor(token)];

      // Assert
      expect(marks, everyElement(isNotNull));
      expect(marks.toSet(), hasLength(tokens.length));
    });

    test('should_give_every_piece_number_its_own_mark_across_the_scale', () {
      // Arrange
      final numbers = List.generate(8, (i) => 'piece-$i');

      // Act
      final marks = [for (final token in numbers) palette.markFor(token)];

      // Assert
      expect(marks.toSet(), hasLength(8));
    });

    test('should_repeat_the_mark_when_the_colour_repeats', () {
      // Arrange
      const first = 'piece-3';
      const again = 'piece-11';

      // Act
      final same = palette.markFor(first) == palette.markFor(again);

      // Assert
      expect(same, isTrue);
      expect(palette.colorFor(first), palette.colorFor(again));
    });

    test('should_give_no_mark_when_the_token_is_a_numbered_tile', () {
      // Arrange
      const token = 'tile-64';

      // Act
      final mark = palette.markFor(token);

      // Assert
      expect(mark, isNull);
    });

    test('should_give_no_mark_when_there_is_no_colour', () {
      // Arrange
      const String? none = null;

      // Act
      final marks = [palette.markFor(none), palette.markFor('mystery')];

      // Assert
      expect(marks, [null, null]);
    });
  });
}
