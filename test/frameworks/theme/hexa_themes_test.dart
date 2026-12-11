import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/frameworks/l10n/generated/app_localizations_en.dart';
import 'package:hexablock_app/frameworks/l10n/generated/app_localizations_es.dart';
import 'package:hexablock_app/frameworks/theme/cell_finish.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/theme/hexa_themes.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/contrast.dart';

void main() {
  test('should_name_each_theme_once_when_themes_are_listed', () {
    // Arrange
    const themes = hexaThemes;

    // Act
    final ids = [for (final theme in themes) theme.id];

    // Assert
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids.first, HexaTheme.dark.id);
  });

  test('should_name_every_theme_in_both_languages_when_themes_are_listed', () {
    // Arrange
    final ids = [for (final theme in hexaThemes) theme.id];

    // Act
    final names = [
      for (final id in ids) AppLocalizationsEn().themeName(id),
      for (final id in ids) AppLocalizationsEs().themeName(id),
    ];

    // Assert
    expect(names.toSet().intersection(ids.toSet()), isEmpty);
  });

  // The settings only know the name of the default theme.
  test('should_be_the_first_theme_when_it_is_the_default_setting', () {
    // Arrange
    const id = UserSettings.defaultTheme;

    // Act
    final first = hexaThemes.first.id;

    // Assert
    expect(first, id);
  });

  test('should_find_the_theme_when_its_id_is_known', () {
    // Arrange
    const ids = ['default', 'pixel'];

    // Act
    final found = [for (final id in ids) hexaThemeOf(id).id];

    // Assert
    expect(found, ids);
  });

  test('should_use_the_default_theme_when_the_id_is_unknown', () {
    // Arrange
    const id = 'removed-theme';

    // Act
    final theme = hexaThemeOf(id);

    // Assert
    expect(theme, HexaTheme.dark);
  });

  test('should_start_with_the_default_theme_when_nothing_was_chosen', () {
    // Arrange
    const settings = UserSettings.defaults();

    // Act
    final theme = settings.theme;

    // Assert
    expect(theme, HexaTheme.dark.id);
  });

  group('the default theme', () {
    const theme = HexaTheme.dark;

    test('should_keep_todays_screen_colours_when_theme_is_the_default', () {
      // Arrange
      final red = theme.pieceColors['red'];
      final orange = theme.pieceColors['orange'];

      // Act
      final data = buildHexaThemeData(theme);

      // Assert
      expect(theme.text, Colors.white);
      expect(theme.accentText, theme.accent);
      expect(theme.errorText, red);
      expect(theme.warningText, orange);
      expect(data.brightness, Brightness.dark);
      expect(data.colorScheme.primary, theme.accent);
      expect(data.colorScheme.onPrimary, theme.onAccent);
    });

    test('should_keep_todays_cell_colours_when_theme_is_the_default', () {
      // Arrange
      const todaysTiles = {
        'tile-2': Color(0xFF9AD1FF),
        'tile-4': Color(0xFF6FB8FF),
        'tile-8': Color(0xFFFFB547),
        'tile-16': Color(0xFFFF8A47),
        'tile-32': Color(0xFFFF5C7A),
        'tile-64': Color(0xFFE23E6B),
        'tile-128': Color(0xFFFFE066),
        'tile-256': Color(0xFFF7D13A),
        'tile-512': Color(0xFF3DDC97),
        'tile-1024': Color(0xFF2FBF86),
        'tile-2048': Color(0xFFB36BFF),
      };

      // Act
      final tiles = theme.tileColors;
      final extra = theme.extraPieceColors;

      // Assert
      expect(tiles, todaysTiles);
      expect(extra, const [Color(0xFFFF8FD6), Color(0xFF2EE6D6)]);
    });
  });

  for (final theme in hexaThemes) {
    group('theme ${theme.id}', () {
      final veils = theme.texture.colors;

      test('should_make_every_text_readable_when_the_theme_is_on', () {
        // Arrange
        final pairs = <String, (Color, Color)>{
          'text on background': (theme.text, theme.background),
          'text on surface': (theme.text, theme.surface),
          'label on background': (theme.hudLabel, theme.background),
          'label on surface': (theme.hudLabel, theme.surface),
          'hint on background': (theme.hintText, theme.background),
          'hint on surface': (theme.hintText, theme.surface),
          'accent on background': (theme.accentText, theme.background),
          'accent on surface': (theme.accentText, theme.surface),
          'warning on surface': (theme.warningText, theme.surface),
          'error on background': (theme.errorText, theme.background),
          'button': (theme.onAccent, theme.accent),
        };

        // Act
        final tooWeak = _below(4.5, veils, pairs);

        // Assert
        expect(tooWeak, isEmpty);
      });

      test('should_make_framework_texts_readable_when_the_theme_is_on', () {
        // Arrange
        final scheme = buildHexaThemeData(theme).colorScheme;
        final pairs = <String, (Color, Color)>{
          'text': (scheme.onSurface, scheme.surface),
          'secondary text': (scheme.onSurfaceVariant, scheme.surface),
          'dialog': (scheme.onSurface, scheme.surfaceContainerHigh),
          'dialog text': (scheme.onSurfaceVariant, scheme.surfaceContainerHigh),
          'dialog button': (scheme.primary, scheme.surfaceContainerHigh),
          'field error': (scheme.error, scheme.surface),
          'plain button': (scheme.primary, scheme.surface),
          'filled button': (scheme.onPrimary, scheme.primary),
          'chosen segment': (
            scheme.onSecondaryContainer,
            scheme.secondaryContainer,
          ),
        };

        // Act
        final tooWeak = _below(4.5, veils, pairs);

        // Assert
        expect(tooWeak, isEmpty);
      });

      test('should_make_numbers_and_marks_visible_when_cells_are_coloured', () {
        // Arrange
        final finish = theme.cellFinish;
        final pieces = [...theme.pieceColors.values, ...theme.extraPieceColors];
        final pairs = {
          for (final MapEntry(key: token, value: base)
              in theme.tileColors.entries)
            'number on $token': _inked(finish, base, finish.labelOn(base)),
          for (final (index, base) in pieces.indexed)
            'mark on piece $index': _inked(finish, base, finish.markOn(base)),
        };

        // Act
        final tooWeak = _below(3, veils, pairs);

        // Assert
        expect(tooWeak, isEmpty);
      });

      test('should_make_empty_cells_visible_when_the_theme_is_on', () {
        // Arrange
        final edge = theme.emptyCellBorder;
        final pairs = {
          'edge on background': (edge, theme.background),
          'edge on surface': (edge, theme.surface),
          'edge on empty cell': (edge, theme.emptyCell),
        };

        // Act
        final tooWeak = _below(3, veils, pairs);

        // Assert
        expect(tooWeak, isEmpty);
      });

      test('should_fit_the_steps_in_the_tile_when_there_is_a_texture', () {
        // Arrange
        final texture = theme.texture;

        // Act
        final counts = [
          for (final layer in texture.lines) texture.tileSize / layer.step,
          for (final layer in texture.marks) texture.tileSize / layer.step,
        ];
        final roomy = [
          for (final layer in texture.marks)
            layer.maxLength + layer.width <= layer.step,
        ];

        // Assert
        for (final count in counts) {
          expect(count, moreOrLessEquals(count.roundToDouble()));
        }
        expect(roomy, everyElement(isTrue));
      });

      test('should_make_the_cues_visible_when_they_are_over_empty_cells', () {
        // Arrange
        final pairs = {
          'fits': (theme.cues.fits, theme.emptyCell),
          'does not fit': (theme.cues.refused, theme.emptyCell),
          'points': (theme.cues.points, theme.cues.pointsEdge),
          'idle hint': (theme.cues.hint, theme.cues.hintEdge),
        };

        // Act
        final tooWeak = _below(3, veils, pairs);

        // Assert
        expect(tooWeak, isEmpty);
      });

      test('should_colour_every_token_when_compared_with_the_default', () {
        // Arrange
        const reference = HexaTheme.dark;

        // Act
        final pieces = theme.pieceColors.keys.toList();
        final tiles = theme.tileColors.keys.toList();

        // Assert
        // In the same order too: it decides the mark of each colour.
        expect(pieces, reference.pieceColors.keys.toList());
        expect(tiles, reference.tileColors.keys.toList());
        expect(
          theme.extraPieceColors,
          hasLength(reference.extraPieceColors.length),
        );
      });
    });
  }
}

/// The ink and the face of a cell of colour [base], both as the eye sees them.
(Color, Color) _inked(CellFinish finish, Color base, Color ink) {
  final face = finish.faceOf(base);
  return (Color.alphaBlend(ink, face), face);
}

/// The pairs whose contrast under the [veils] is below [least], to read in
/// the failure message.
Map<String, double> _below(
  double least,
  List<Color> veils,
  Map<String, (Color, Color)> pairs,
) => {
  for (final MapEntry(key: name, value: (ink, surface)) in pairs.entries)
    if (contrastUnder(veils, ink, surface) case final ratio when ratio < least)
      name: ratio,
};
