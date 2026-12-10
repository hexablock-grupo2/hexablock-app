import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/fake_api.dart';
import '../support/fake_phone.dart';

Map<String, Object> _entry(String game, int best) => {
  'gameId': game,
  'bestScore': best,
  'levels': <Object>[],
};

Map<String, Object> _result(String game, int score) => {
  'gameId': game,
  'outcome': 'defeat',
  'score': score,
};

/// Lets the requests of the fake server reach it.
Future<void> _settle() async {
  for (var turn = 0; turn < 20; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late FakeApi server;
  late FakePhone phone;

  setUp(() {
    server = FakeApi();
    phone = FakePhone(server);
  });

  /// Ana logs in, scores 500 in Lines, syncs and logs out.
  Future<void> anaPlaysAndLeaves() async {
    await phone.logIn('ana');
    await phone.play(linesGame, 500);
    await phone.sync();
    await phone.logOut();
  }

  group('A second account on the same device', () {
    test('should_show_nothing_of_the_first_when_it_logs_in', () async {
      // Arrange
      await anaPlaysAndLeaves();

      // Act
      await phone.logIn('bob');

      // Assert
      expect(await phone.scores(), isEmpty);
    });

    test('should_sync_only_its_own_progress_when_it_logs_in', () async {
      // Arrange
      await anaPlaysAndLeaves();
      await phone.logIn('bob');
      await phone.play(mergeGame, 64);

      // Act
      await phone.sync();

      // Assert
      expect(server.sentBy('bob', 'PUT'), [
        [_entry('hexa-merge', 64)],
      ]);
      expect(server.sentBy('bob', 'POST'), [_result('hexa-merge', 64)]);
      expect(server.progress[FakeApi.idOf('bob')], {'hexa-merge': 64});
      expect(server.progress[FakeApi.idOf('ana')], {'hexa-lines': 500});
    });

    test(
      'should_send_its_lower_score_when_the_first_sent_a_higher_one',
      () async {
        // Arrange
        await anaPlaysAndLeaves();
        await phone.logIn('bob');
        await phone.play(linesGame, 90);

        // Act
        await phone.sync();

        // Assert
        expect(server.sentBy('bob', 'POST'), [_result('hexa-lines', 90)]);
        expect(await phone.scores(), {linesGame: 90});
      },
    );

    test('should_give_the_first_everything_back_when_it_returns', () async {
      // Arrange
      await anaPlaysAndLeaves();
      await phone.logIn('bob');
      await phone.play(linesGame, 900);
      await phone.sync();
      await phone.logOut();

      // Act
      await phone.logIn('ana');
      final beforeSync = await phone.scores();
      await phone.sync();

      // Assert
      expect(beforeSync, {linesGame: 500});
      expect(await phone.scores(), {linesGame: 500});
      expect(server.sentBy('ana', 'POST'), [_result('hexa-lines', 500)]);
    });

    test('should_keep_what_the_first_did_not_sync_when_it_returns', () async {
      // Arrange
      await anaPlaysAndLeaves();
      await phone.play(mergeGame, 128);
      await phone.logIn('bob');
      await phone.sync();
      await phone.logOut();

      // Act
      await phone.logIn('ana');
      await phone.sync();

      // Assert
      expect(server.progress[FakeApi.idOf('ana')], {
        'hexa-lines': 500,
        'hexa-merge': 128,
      });
      expect(server.progress[FakeApi.idOf('bob')], isEmpty);
    });

    test('should_keep_its_progress_apart_when_the_app_restarts', () async {
      // Arrange
      await anaPlaysAndLeaves();
      await phone.logIn('bob');
      await phone.play(linesGame, 90);

      // Act
      final scores = await phone.restarted().scores();

      // Assert
      expect(scores, {linesGame: 90});
    });
  });

  group('Progress made before anyone logged in', () {
    test('should_go_to_the_first_account_when_it_logs_in', () async {
      // Arrange
      server.progress[FakeApi.idOf('ana')] = {
        'hexa-lines': 50,
        'hexa-merge': 256,
      };
      await phone.play(linesGame, 70);
      await phone.play(mergeGame, 32);

      // Act
      await phone.logIn('ana');
      await phone.sync();

      // Assert
      expect(await phone.scores(), {linesGame: 70, mergeGame: 256});
      expect(server.progress[FakeApi.idOf('ana')], {
        'hexa-lines': 70,
        'hexa-merge': 256,
      });
    });

    test('should_not_go_to_the_second_account_when_it_logs_in', () async {
      // Arrange
      await phone.play(linesGame, 70);
      await phone.logIn('ana');
      await phone.logOut();

      // Act
      await phone.logIn('bob');
      await phone.sync();

      // Assert
      expect(await phone.scores(), isEmpty);
      expect(server.progress[FakeApi.idOf('bob')], isEmpty);
    });

    test('should_not_be_sent_when_nobody_is_logged_in', () async {
      // Arrange
      await phone.play(linesGame, 70);

      // Act
      final result = await phone.trySync();

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(server.calls, isEmpty);
    });
  });

  group('After the session ends', () {
    test('should_keep_showing_the_progress_when_the_player_logs_out', () async {
      // Arrange
      await anaPlaysAndLeaves();

      // Act
      final scores = await phone.restarted().scores();

      // Assert
      expect(scores, {linesGame: 500});
    });

    test('should_keep_the_progress_when_the_session_expires', () async {
      // Arrange
      await phone.logIn('ana');
      await phone.play(linesGame, 500);
      server.expireSessions();

      // Act
      final result = await phone.trySync();

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(await phone.session.isAuthenticated(), isFalse);
      expect(await phone.scores(), {linesGame: 500});
    });

    test('should_sync_offline_games_when_the_same_account_returns', () async {
      // Arrange
      await phone.logIn('ana');
      server.expireSessions();
      await mustFail(phone.trySync());
      await phone.play(linesGame, 700);

      // Act
      await phone.logIn('ana');
      await phone.sync();

      // Assert
      expect(server.progress[FakeApi.idOf('ana')], {'hexa-lines': 700});
    });
  });

  group('A login that is interrupted', () {
    test('should_change_nothing_when_the_tokens_cannot_be_saved', () async {
      // Arrange
      await anaPlaysAndLeaves();
      phone.secrets.failWrites = true;

      // Act
      final result = await phone.tryLogIn('bob');

      // Assert
      expect(errorOf(result), const AppError.storageUnavailable());
      expect(await phone.scores(), {linesGame: 500});
    });

    test(
      'should_send_nothing_when_the_app_dies_before_the_owner_is_saved',
      () async {
        // Arrange
        await anaPlaysAndLeaves();
        phone.device.failWritesOf.add('progress-owner');
        await mustFail(phone.tryLogIn('bob'));
        final restarted = phone.restarted();

        // Act
        final result = await restarted.trySync();

        // Assert
        expect(errorOf(result), AdapterErrors.unauthenticated);
        expect(await restarted.session.isAuthenticated(), isFalse);
        expect(await restarted.scores(), {linesGame: 500});
        expect(server.sentBy('bob', 'GET'), isEmpty);
        expect(server.sentBy('bob', 'PUT'), isEmpty);
      },
    );

    test(
      'should_give_guest_progress_once_when_the_first_login_is_repeated',
      () async {
        // Arrange
        await phone.play(linesGame, 70);
        phone.device.failWritesOf.add('progress-owner');
        await mustFail(phone.tryLogIn('ana'));
        phone.device.failWritesOf.clear();
        final restarted = phone.restarted();

        // Act
        await restarted.logIn('ana');
        await restarted.sync();
        await restarted.logIn('bob');
        await restarted.sync();

        // Assert
        expect(server.progress[FakeApi.idOf('ana')], {'hexa-lines': 70});
        expect(server.progress[FakeApi.idOf('bob')], isEmpty);
      },
    );

    test(
      'should_repair_the_owner_record_when_a_login_follows_damage',
      () async {
        // Arrange
        await anaPlaysAndLeaves();
        phone.device.texts['progress-owner'] = '{broken';
        expectUnreadable(await phone.progress.loadAll());

        // Act
        await phone.logIn('bob');
        await phone.play(linesGame, 90);

        // Assert
        expect(await phone.scores(), {linesGame: 90});
        await mustSucceed(phone.reset.execute(const ResetProgress(linesGame)));
        expect(await phone.scores(), isEmpty);
      },
    );

    test(
      'should_hand_nothing_old_to_anyone_when_the_record_was_repaired',
      () async {
        // Arrange
        await anaPlaysAndLeaves();
        phone.device.texts['progress-owner'] = '{broken';
        await phone.logIn('bob');
        await phone.logOut();

        // Act
        await phone.logIn('ana');

        // Assert
        expect(await phone.scores(), isEmpty);
      },
    );

    test(
      'should_fail_and_keep_the_record_when_the_device_cannot_read_it',
      () async {
        // Arrange
        await anaPlaysAndLeaves();
        final record = phone.device.texts['progress-owner'];
        phone.device.failReads = true;

        // Act
        final result = await phone.tryLogIn('bob');

        // Assert
        expectUnreadable(result);
        expect(phone.device.texts['progress-owner'], record);
      },
    );
  });

  group('Tokens and progress from a build that had no owner record', () {
    test('should_act_as_guest_until_the_next_login_and_then_inherit', () async {
      // Arrange
      await phone.logIn('ana');
      await phone.play(linesGame, 70);
      phone.device.texts.remove('progress-owner');
      final updated = phone.restarted();
      final callsBefore = server.calls.length;

      // Act
      final beforeLogin = await updated.trySync();
      final sentBeforeLogin = server.calls.length - callsBefore;
      final authenticated = await updated.session.isAuthenticated();
      final scoresBeforeLogin = await updated.scores();
      await updated.logIn('ana');
      await updated.sync();

      // Assert
      expect(errorOf(beforeLogin), AdapterErrors.unauthenticated);
      expect(sentBeforeLogin, 0);
      expect(authenticated, isFalse);
      expect(scoresBeforeLogin, {linesGame: 70});
      expect(server.progress[FakeApi.idOf('ana')], {'hexa-lines': 70});
      await updated.logIn('bob');
      expect(await updated.scores(), isEmpty);
    });
  });

  group('A request in flight while the account changes', () {
    test('should_keep_both_accounts_apart_when_a_pull_answers_late', () async {
      // Arrange
      await phone.logIn('ana');
      await phone.play(linesGame, 500);
      server.progress[FakeApi.idOf('ana')] = {'hexa-merge': 256};
      server.hold('GET');
      final late = phone.trySync();
      await _settle();
      await phone.logOut();
      await phone.logIn('bob');

      // Act
      server.release();
      final result = await late;

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(server.sentBy('bob', 'PUT'), isEmpty);
      expect(await phone.scores(), isEmpty);
      await phone.logIn('ana');
      expect(await phone.scores(), {linesGame: 500, mergeGame: 256});
    });

    test(
      'should_not_repeat_a_push_for_the_other_account_when_it_answers_401',
      () async {
        // Arrange
        await phone.logIn('ana');
        await phone.play(linesGame, 500);
        server.hold('PUT');
        final late = phone.trySync();
        await _settle();
        server.expireSessions();
        await phone.logIn('bob');

        // Act
        server.release();
        final result = await late;

        // Assert
        expect(errorOf(result), AdapterErrors.unauthenticated);
        expect(server.sentBy('bob', 'PUT'), isEmpty);
        expect(await phone.session.isAuthenticated(), isTrue);
      },
    );

    test(
      'should_record_the_result_for_its_sender_when_it_answers_late',
      () async {
        // Arrange
        await phone.logIn('ana');
        await phone.play(linesGame, 500);
        server.hold('POST');
        final late = phone.syncLeaderboard.execute(const SyncLeaderboard());
        await _settle();
        await phone.logIn('bob');
        await phone.play(linesGame, 90);

        // Act
        server.release();
        final result = await late;
        await phone.sync();

        // Assert
        expect(result.isSuccess, isTrue);
        expect(server.sentBy('ana', 'POST'), [_result('hexa-lines', 500)]);
        expect(server.sentBy('bob', 'POST'), [_result('hexa-lines', 90)]);
      },
    );
  });

  group('Reset progress with several accounts', () {
    test('should_reset_only_the_current_account_when_there_are_two', () async {
      // Arrange
      await anaPlaysAndLeaves();
      await phone.logIn('bob');
      await phone.play(linesGame, 90);

      // Act
      final result = await phone.reset.execute(const ResetProgress(linesGame));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(await phone.scores(), isEmpty);
      await phone.logIn('ana');
      expect(await phone.scores(), {linesGame: 500});
    });

    test(
      'should_not_send_the_results_again_when_the_progress_comes_back',
      () async {
        // Arrange
        await phone.logIn('ana');
        await phone.play(linesGame, 500);
        await phone.sync();
        await mustSucceed(phone.reset.execute(const ResetProgress(linesGame)));

        // Act
        await phone.sync();

        // Assert
        expect(await phone.scores(), {linesGame: 500});
        expect(server.sentBy('ana', 'POST'), hasLength(1));
      },
    );
  });
}
