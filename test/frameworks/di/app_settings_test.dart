import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/theme/hexa_themes.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_rig.dart';
import '../../support/game_scripts.dart';

void _unlockPaperWithFitProgress(AppRig rig) {
  rig.preferences.data['progress.hexa-fit'] = jsonEncode({
    'gameId': 'hexa-fit',
    'levels': [
      for (var i = 1; i <= 8; i++)
        {
          'levelId': 'hexa-fit-${i.toString().padLeft(2, '0')}',
          'completed': true,
          'best': 100,
          'stars': 2,
        },
    ],
  });
}

void _unlockPixelWithMergeScore(AppRig rig) {
  rig.preferences.data['progress.hexa-merge'] = jsonEncode({
    'gameId': 'hexa-merge',
    'bestScore': 1000,
    'levels': <Object>[],
  });
}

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
      await rig.tap(find.text('Light Mode'));

      // Assert
      expect(shown(rig), hexaThemeOf('light'));
      await rig.goBack();
      expect(shown(rig), hexaThemeOf('light'));
    });

    appTest('should_unlock_theme_when_variant_milestone_is_reached', (
      rig,
    ) async {
      // Arrange: Paper is initially locked (0/8 Hexa Fit levels)
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));
      expect(find.text('HEXA FIT: 0/8 levels'), findsOneWidget);
      await rig.tap(find.text('Paper'));
      expect(shown(rig), HexaTheme.dark);
      await rig.close();

      // Act: reach 8 completed levels in Hexa Fit and reopen Settings
      _unlockPaperWithFitProgress(rig);
      await rig.open();
      await rig.tap(find.byTooltip('Settings'));
      await rig.tap(find.text('Paper'));

      // Assert
      expect(shown(rig), hexaThemeOf('paper'));
    });

    appTest(
      'should_unlock_and_alert_immediately_when_eighth_fit_level_is_completed',
      (rig) async {
        // Arrange: 7 levels completed (02..08), winning level 01 completes 8/15
        rig.preferences.data['progress.hexa-fit'] = jsonEncode({
          'gameId': 'hexa-fit',
          'levels': [
            for (var i = 2; i <= 8; i++)
              {
                'levelId': 'hexa-fit-${i.toString().padLeft(2, '0')}',
                'completed': true,
                'best': 100,
                'stars': 2,
              },
          ],
        });
        await rig.open();

        // Act: win level 1 of Hexa Fit
        await hexaFit.start(rig);
        await rig.placeFirstPiece(0, 0);
        await rig.placeFirstPiece(2, 0);

        // Assert: alert pops immediately and Paper is selectable in Settings
        expect(
          find.text(
            'Theme unlocked: Paper! You can now choose it in Settings.',
          ),
          findsOneWidget,
        );
        await rig.waitForResult();
        await rig.tap(find.text('Back to home'));
        await rig.tap(find.byTooltip('Settings'));
        await rig.tap(find.text('Paper'));
        expect(shown(rig), hexaThemeOf('paper'));
      },
    );

    appTest('should_keep_the_theme_when_the_app_is_opened_again', (rig) async {
      // Arrange
      _unlockPixelWithMergeScore(rig);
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
      await rig.tap(find.text('Light Mode'));

      // Assert
      expect(shown(rig), hexaThemeOf('light'));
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
