import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/theme/hexa_themes.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_rig.dart';
import '../../support/game_scripts.dart';

/// Asks to reset the progress of Hexa Fit, the second game of the settings.
Future<void> _askToResetFit(AppRig rig) async {
  await rig.tap(find.byTooltip('Settings'));
  await rig.tap(find.widgetWithText(OutlinedButton, 'Reset').at(1));
}

/// Resets the progress of Hexa Fit and comes back to the home screen.
Future<void> _resetFit(AppRig rig) async {
  await _askToResetFit(rig);
  await rig.tap(find.widgetWithText(TextButton, 'Reset'));
  await rig.goBack();
}

void main() {
  group('language', () {
    appTest('should_change_every_text_when_another_language_is_chosen', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));

      // Act
      await rig.tap(find.text('Español'));

      // Assert
      expect(find.text('Silenciar efectos de sonido'), findsOneWidget);
      await rig.tap(find.byType(BackButton));
      expect(find.text('Jugar'), findsNWidgets(4));
    });

    appTest('should_keep_the_language_when_the_app_is_opened_again', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));
      await rig.tap(find.text('Español'));
      await rig.close();

      // Act
      await rig.open();

      // Assert
      expect(find.text('Jugar'), findsNWidgets(4));
    });
  });

  group('theme', () {
    HexaTheme shown(AppRig rig) =>
        Theme.of(rig.tester.element(find.byType(Scaffold).first))
            .extension<HexaTheme>()!;

    appTest('should_change_every_screen_when_another_theme_is_chosen', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));

      // Act
      await rig.tap(find.text('Paper'));

      // Assert
      expect(shown(rig), hexaThemeOf('paper'));
      await rig.goBack();
      expect(shown(rig), hexaThemeOf('paper'));
    });

    appTest('should_keep_the_theme_when_the_app_is_opened_again', (rig) async {
      // Arrange
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));
      await rig.tap(find.text('Pixel'));
      await rig.close();

      // Act
      await rig.open();

      // Assert
      expect(shown(rig), hexaThemeOf('pixel'));
    });

    appTest('should_keep_the_mutes_when_a_theme_is_chosen_over_an_old_file', (
      rig,
    ) async {
      // Arrange
      rig.preferences.saveSettings(soundMuted: true);
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));

      // Act
      await rig.tap(find.text('Candy'));

      // Assert
      expect(shown(rig), hexaThemeOf('candy'));
      final switches = rig.tester.widgetList<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(switches.map((tile) => tile.value), [true, false]);
    });

    appTest('should_use_the_default_theme_when_the_saved_one_is_unknown', (
      rig,
    ) async {
      // Arrange
      rig.preferences.saveSettings(theme: 'removed-theme');

      // Act
      await rig.open();

      // Assert
      expect(shown(rig), HexaTheme.dark);
    });
  });

  group('reset', () {
    appTest('should_lock_the_levels_again_when_the_progress_is_reset', (
      rig,
    ) async {
      // Arrange
      await rig.open();
      await winFirstFitLevel(rig);
      final before = await lockedLevels(rig, 'HEXA FIT');

      // Act
      await _resetFit(rig);

      // Assert
      expect(before, 13);
      expect(await lockedLevels(rig, 'HEXA FIT'), 14);
    });

    appTest('should_stay_reset_when_the_app_is_opened_again', (rig) async {
      // Arrange
      await rig.open();
      await winFirstFitLevel(rig);
      await _resetFit(rig);
      await rig.close();

      // Act
      await rig.open();

      // Assert
      expect(await lockedLevels(rig, 'HEXA FIT'), 14);
    });

    appTest('should_bring_the_progress_back_when_the_account_syncs', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      await winFirstFitLevel(rig);
      await rig.logIn('ana');
      rig.server.unreachable = true;
      await _resetFit(rig);
      final beforeTheSync = await lockedLevels(rig, 'HEXA FIT');
      await rig.waitForRetries();
      rig.server.unreachable = false;

      // Act
      await rig.tap(find.byTooltip('Settings'));
      await rig.goBack();

      // Assert
      expect(beforeTheSync, 14);
      expect(await lockedLevels(rig, 'HEXA FIT'), 13);
    });

    appTest('should_say_that_the_account_keeps_it_when_a_reset_is_asked', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();

      // Act
      await _askToResetFit(rig);

      // Assert
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining(
            "the next sync brings your account's progress back",
          ),
        ),
        findsOneWidget,
      );
    });
  });
}
