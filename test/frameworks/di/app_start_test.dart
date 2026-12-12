import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/di/app_launcher.dart';
import 'package:hexablock_app/frameworks/presentation/home/variant_card.dart';
import 'package:hexablock_app/frameworks/presentation/welcome/welcome_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_rig.dart';

void main() {
  group('welcome', () {
    appTest('should_show_welcome_screen_first_and_enter_home_on_tap', (
      rig,
    ) async {
      // Act
      await rig.open(enterHome: false);

      // Assert
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(VariantCard), findsNothing);

      // Act
      await rig.tap(find.text('Start playing'));

      // Assert
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(VariantCard), findsNWidgets(4));
    });
  });

  group('offline', () {
    appTest('should_show_the_four_games_when_the_app_starts_offline', (
      rig,
    ) async {
      // Act
      await rig.open();

      // Assert
      expect(find.byType(VariantCard), findsNWidgets(4));
      for (final title in [
        'HEXA LINES',
        'HEXA FIT',
        'HEXA SORT',
        'HEXA MERGE',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
    });

    appTest('should_offer_no_account_when_there_is_no_server', (rig) async {
      // Act
      await rig.open();

      // Assert
      expect(find.byTooltip('Account'), findsNothing);
      expect(find.byTooltip('Leaderboard'), findsNothing);
      expect(rig.server.requests, isEmpty);
    });

    appTest('should_say_why_it_is_offline_when_the_api_url_is_not_valid', (
      rig,
    ) async {
      // Act
      await rig.open(apiBaseUrl: 'not-an-address');

      // Assert
      expect(find.byType(VariantCard), findsNWidgets(4));
      expect(find.byTooltip('Account'), findsNothing);
      expect(rig.logger.lines, contains(contains('API_BASE_URL')));
    });

    appTest('should_not_log_the_api_url_when_it_was_left_out', (rig) async {
      // Act
      await rig.open();

      // Assert
      expect(rig.logger.lines, isNot(contains(contains('API_BASE_URL'))));
    });
  });

  group('language', () {
    appTest('should_use_the_saved_language_when_the_app_starts', (rig) async {
      // Arrange
      rig.preferences.data['settings'] =
          '{"language":"es","soundMuted":false,"musicMuted":false}';

      // Act
      await rig.open();

      // Assert
      expect(find.byTooltip('Ajustes'), findsOneWidget);
    });
  });

  group('a start that fails', () {
    appTest('should_say_what_happened_when_the_storage_cannot_be_read', (
      rig,
    ) async {
      // Arrange
      rig.preferences.broken = true;

      // Act
      await rig.open();

      // Assert
      expect(find.text('The saved data could not be read.'), findsOneWidget);
      expect(find.byType(VariantCard), findsNothing);
      expect(rig.heard, isEmpty);
    });

    appTest('should_show_the_games_when_the_retry_finds_the_storage', (
      rig,
    ) async {
      // Arrange
      rig.preferences.broken = true;
      await rig.open();
      rig.preferences.broken = false;

      // Act
      await rig.tap(find.text('Retry'));
      await rig.tap(find.text('Start playing'));

      // Assert
      expect(find.byType(VariantCard), findsNWidgets(4));
    });

    testWidgets('should_say_something_went_wrong_when_the_wiring_throws', (
      tester,
    ) async {
      // Arrange
      final logger = MemoryLogger();
      final launcher = AppLauncher(
        logger: logger,
        compose: () => throw StateError('a secret'),
      );

      // Act
      await tester.pumpWidget(launcher);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Something went wrong. Try again.'), findsOneWidget);
      expect(logger.lines.single, contains('StateError'));
      expect(logger.lines.single, isNot(contains('a secret')));
    });
  });

  group('the end of the app', () {
    appTest('should_close_the_connection_when_the_app_closes', (rig) async {
      // Arrange
      await rig.openOnline();

      // Act
      await rig.close();

      // Assert
      expect(rig.server.closed, isTrue);
      expect(find.byType(Scaffold), findsNothing);
    });
  });
}
