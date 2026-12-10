import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/presentation/home/variant_card.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_rig.dart';
import '../../support/game_scripts.dart';

void main() {
  group('login', () {
    appTest('should_send_what_the_guest_won_when_a_player_logs_in', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      await winFirstFitLevel(rig);

      // Act
      await rig.logIn('ana');

      // Assert
      final level = {
        'levelId': 'hexa-fit-01',
        'completed': true,
        'best': isPositive,
        'stars': 3,
      };
      expect(rig.server.progress['ana']!['hexa-fit'], {
        'gameId': 'hexa-fit',
        'levels': [level],
      });
      expect(rig.server.results.map((sent) => sent.account), ['ana']);
      expect(rig.server.results.single.result, {
        'gameId': 'hexa-fit',
        'levelId': 'hexa-fit-01',
        'outcome': 'victory',
        'stars': 3,
      });
    });

    appTest('should_log_no_secret_when_a_player_logs_in', (rig) async {
      // Arrange
      await rig.openOnline();

      // Act
      await rig.logIn('ana');

      // Assert
      final log = rig.logger.lines.join('\n');
      expect(log, contains('Login succeeded'));
      expect(rig.server.tokens, isNotEmpty);
      for (final secret in [...rig.server.tokens, AppRig.password]) {
        expect(log, isNot(contains(secret)));
      }
    });

    appTest('should_keep_the_session_when_the_app_is_opened_again', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      await rig.logIn('ana');
      await rig.close();
      rig.server.requests.clear();

      // Act
      await rig.openOnline();

      // Assert
      expect(rig.server.requests, ['GET /progress', 'PUT /progress']);
    });
  });

  group('two accounts on one phone', () {
    appTest('should_hide_the_progress_of_the_first_when_the_second_logs_in', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      await winFirstFitLevel(rig);
      await rig.logIn('ana');
      final lockedForAna = await lockedLevels(rig, 'HEXA FIT');

      // Act
      await rig.logIn('bea');

      // Assert
      expect(lockedForAna, 13);
      expect(await lockedLevels(rig, 'HEXA FIT'), 14);
      expect(rig.server.progress['bea'], isEmpty);
      expect(rig.server.results.map((sent) => sent.account), ['ana']);
    });

    appTest('should_send_a_result_only_for_its_player_when_a_level_ends', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      await rig.logIn('ana');
      await rig.logIn('bea');
      await hexaFit.start(rig);

      // Act
      await finishFirstFitLevel(rig);

      // Assert
      expect(rig.server.results.map((sent) => sent.account), ['bea']);
    });

    appTest('should_show_the_progress_again_when_the_first_comes_back', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      await winFirstFitLevel(rig);
      await rig.logIn('ana');
      await rig.logIn('bea');

      // Act
      await rig.logIn('ana');

      // Assert
      expect(await lockedLevels(rig, 'HEXA FIT'), 13);
      expect(rig.server.results, hasLength(1));
    });
  });

  group('leaderboard', () {
    appTest('should_show_the_stars_of_the_player_when_a_level_was_won', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      await winFirstFitLevel(rig);
      await rig.logIn('ana');

      // Act
      await rig.tap(find.byTooltip('Leaderboard'));
      await rig.tap(find.text('HEXA FIT'));

      // Assert
      expect(find.text('ana'), findsOneWidget);
      expect(find.text('3 ★'), findsOneWidget);
    });

    appTest('should_log_no_player_name_when_a_leaderboard_is_read', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      await winFirstFitLevel(rig);
      await rig.logIn('ana');

      // Act
      await rig.tap(find.byTooltip('Leaderboard'));
      await rig.tap(find.text('HEXA FIT'));

      // Assert
      expect(rig.logger.lines, contains(endsWith('1 entries')));
      expect(rig.logger.lines, isNot(contains(contains('LeaderboardEntry('))));
    });
  });

  group('levels', () {
    appTest('should_add_the_levels_of_the_server_when_it_has_new_ones', (
      rig,
    ) async {
      // Arrange
      rig.server.levels['hexa-sort'] = [
        {
          'id': 'hexa-sort-11',
          'gameId': 'hexa-sort',
          'order': 11,
          'schemaVersion': 1,
          'section': {
            'radius': 2,
            'goals': 1,
            'colors': ['red', 'blue'],
          },
        },
      ];

      // Act
      await rig.openOnline();

      // Assert
      expect(await lockedLevels(rig, 'HEXA SORT'), 10);
    });
  });

  group('no connection', () {
    appTest('should_show_the_games_when_the_server_cannot_be_reached', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      await rig.logIn('ana');
      await rig.close();
      rig.server.unreachable = true;

      // Act
      await rig.openOnline();
      await rig.waitForRetries();

      // Assert
      expect(find.byType(VariantCard), findsNWidgets(4));
      expect(await lockedLevels(rig, 'HEXA FIT'), 14);
    });

    appTest('should_play_at_once_when_the_server_never_answers', (rig) async {
      // Arrange
      await rig.openOnline();
      await rig.logIn('ana');
      await rig.close();
      rig.server.silent = true;

      // Act
      await rig.openOnline();
      await hexaLines.start(rig);
      await hexaLines.firstMove(rig);

      // Assert
      expect(rig.game.moves, 1);
    });

    appTest('should_stop_syncing_when_the_server_never_answers', (rig) async {
      // Arrange
      await rig.openOnline();
      await winFirstFitLevel(rig);
      await rig.logIn('ana');
      await rig.close();
      rig.server.silent = true;
      await rig.openOnline();
      final syncing = find.byType(LinearProgressIndicator).evaluate().length;

      // Act
      await rig.waitForTimeouts();

      // Assert
      expect(syncing, 1);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    appTest('should_go_to_the_next_level_when_the_server_never_answers', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      await rig.logIn('ana');
      await hexaFit.start(rig);
      rig.server.silent = true;
      await finishFirstFitLevel(rig);
      await rig.waitForLevels();

      // Act
      await rig.tap(find.text('Next level'));
      await rig.waitForLevels();

      // Assert
      expect('${rig.game.levelId}', contains('hexa-fit-02'));
    });

    appTest('should_ask_again_once_when_a_login_gets_no_answer', (rig) async {
      // Arrange
      await rig.openOnline();
      rig.server.unreachable = true;

      // Act
      await rig.logIn('ana');
      await rig.waitForRetries();

      // Assert
      expect(
        rig.server.requests.where((sent) => sent == 'POST /auth/login'),
        hasLength(2),
      );
      expect(find.text('No connection. Try again.'), findsOneWidget);
    });

    appTest('should_not_ask_again_when_a_registration_gets_no_answer', (
      rig,
    ) async {
      // Arrange
      await rig.openOnline();
      rig.server.unreachable = true;
      await rig.tap(find.byTooltip('Account'));
      await rig.tap(find.text('Register'));
      await rig.fillIn('email', 'ana@example.com');
      await rig.fillIn('username', 'ana');
      await rig.fillIn('password', AppRig.password);

      // Act
      await rig.tap(find.byKey(const ValueKey('auth-submit')));
      await rig.waitForRetries();

      // Assert
      expect(
        rig.server.requests.where((sent) => sent == 'POST /auth/register'),
        hasLength(1),
      );
    });
  });
}
