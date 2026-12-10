import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../support/api_rig.dart';
import '../support/expect_unreadable.dart';
import '../support/in_memory_key_value_store.dart';

const _fit = GameId('hexa-fit');
const _sort = GameId('hexa-sort');
const _lines = GameId('hexa-lines');
const _merge = GameId('hexa-merge');

LevelProgress _won({int? points, int stars = 0, bool completed = true}) =>
    LevelProgress(
      completed: completed,
      best: points == null
          ? const Optional.empty()
          : Optional.of(Score(points)),
      stars: stars,
    );

PlayerProgress _levels(GameId game, Map<String, LevelProgress> levels) {
  var progress = PlayerProgress.empty(game);
  levels.forEach((id, won) {
    progress = progress.withLevel(LevelId(id), won);
  });
  return progress;
}

PlayerProgress _endless(GameId game, int points) =>
    PlayerProgress.empty(game).withBestScore(Score(points));

PlayerProgress _fitProgress({int stars = 2}) =>
    _levels(_fit, {'hexa-fit-01': _won(points: 1500, stars: stars)});

final _submissions = <GameId, ILeaderboardSubmission>{
  _lines: const EndlessScoreSubmission(),
  _merge: const EndlessScoreSubmission(),
  _sort: const LevelScoreSubmission(),
  _fit: const LevelStarsSubmission(),
};

/// The bodies of the POSTs that [rig] saw.
List<Object?> _bodies(ApiRig rig) => [
  for (final request in rig.sent)
    if (request.method == 'POST') bodyOf(request),
];

void main() {
  late InMemoryKeyValueStore device;

  setUp(() {
    device = InMemoryKeyValueStore();
  });

  HttpLeaderboardGateway gatewayOf(
    ApiRig rig, {
    Map<GameId, ILeaderboardSubmission>? submissions,
  }) => HttpLeaderboardGateway(
    api: rig.api,
    owner: ApiRig.owner,
    submissions: submissions ?? _submissions,
    store: device,
  );

  Future<ApiRig> loggedIn(
    Future<http.Response> Function(http.Request request) respond,
  ) async {
    final rig = ApiRig(respond);
    await rig.logIn();
    return rig;
  }

  group('HttpLeaderboardGateway submit bodies', () {
    test('should_send_stars_without_score_when_fit_progress', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);

      // Act
      final result = await gateway.submit(_fitProgress());

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent.single.method, 'POST');
      expect(rig.sent.single.url.path, '/leaderboards/hexa-fit/results');
      expect(
        rig.sent.single.headers['authorization'],
        'Bearer ${ApiRig.accessToken}',
      );
      expect(bodyOf(rig.sent.single), {
        'gameId': 'hexa-fit',
        'levelId': 'hexa-fit-01',
        'outcome': 'victory',
        'stars': 2,
      });
      expect(rig.sent.single.body, isNot(contains('score')));
    });

    test(
      'should_send_level_and_score_without_stars_when_sort_progress',
      () async {
        // Arrange
        final rig = await loggedIn((_) async => emptyResponse(201));
        final gateway = gatewayOf(rig);
        final progress = _levels(_sort, {'hexa-sort-01': _won(points: 320)});

        // Act
        final result = await gateway.submit(progress);

        // Assert
        expect(result.isSuccess, isTrue);
        expect(rig.sent.single.url.path, '/leaderboards/hexa-sort/results');
        expect(bodyOf(rig.sent.single), {
          'gameId': 'hexa-sort',
          'levelId': 'hexa-sort-01',
          'outcome': 'victory',
          'score': 320,
        });
        expect(rig.sent.single.body, isNot(contains('stars')));
      },
    );

    test('should_send_outcome_and_score_only_when_lines_progress', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);

      // Act
      final result = await gateway.submit(_endless(_lines, 120));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent.single.url.path, '/leaderboards/hexa-lines/results');
      expect(bodyOf(rig.sent.single), {
        'gameId': 'hexa-lines',
        'outcome': 'defeat',
        'score': 120,
      });
    });

    test('should_send_outcome_and_score_only_when_merge_progress', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);

      // Act
      final result = await gateway.submit(_endless(_merge, 2048));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent.single.url.path, '/leaderboards/hexa-merge/results');
      expect(bodyOf(rig.sent.single), {
        'gameId': 'hexa-merge',
        'outcome': 'defeat',
        'score': 2048,
      });
    });

    test('should_send_nothing_when_no_game_was_finished', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);

      // Act
      final lines = await gateway.submit(PlayerProgress.empty(_lines));
      final fit = await gateway.submit(
        _levels(_fit, {'hexa-fit-01': _won(stars: 1, completed: false)}),
      );

      // Assert
      expect(lines.isSuccess, isTrue);
      expect(fit.isSuccess, isTrue);
      expect(rig.sent, isEmpty);
    });

    test('should_send_nothing_when_the_game_has_no_submission', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig, submissions: const {});

      // Act
      final result = await gateway.submit(_endless(_lines, 120));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent, isEmpty);
    });

    test(
      'should_answer_unauthenticated_without_sending_when_no_tokens',
      () async {
        // Arrange
        final rig = ApiRig((_) async => emptyResponse(201));
        final gateway = gatewayOf(rig);

        // Act
        final result = await gateway.submit(_endless(_lines, 120));

        // Assert
        expect(errorOf(result), AdapterErrors.unauthenticated);
        expect(rig.sent, isEmpty);
        expect(device.texts, isEmpty);
      },
    );
  });

  group('HttpLeaderboardGateway sent-once ledger', () {
    test('should_not_resend_result_when_value_did_not_improve', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);
      await mustSucceed(gateway.submit(_endless(_lines, 120)));

      // Act
      final same = await gateway.submit(_endless(_lines, 120));
      final lower = await gateway.submit(_endless(_lines, 90));

      // Assert
      expect(same.isSuccess, isTrue);
      expect(lower.isSuccess, isTrue);
      expect(_bodies(rig), hasLength(1));
    });

    test('should_resend_result_when_value_improved', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);
      await mustSucceed(gateway.submit(_endless(_lines, 120)));

      // Act
      final result = await gateway.submit(_endless(_lines, 121));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(
        [for (final body in _bodies(rig)) (body! as Map)['score']],
        [120, 121],
      );
    });

    test('should_not_resend_stars_when_fit_stars_did_not_improve', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);
      await mustSucceed(gateway.submit(_fitProgress(stars: 2)));

      // Act
      final same = await gateway.submit(_fitProgress(stars: 2));
      final better = await gateway.submit(_fitProgress(stars: 3));

      // Assert
      expect(same.isSuccess, isTrue);
      expect(better.isSuccess, isTrue);
      expect(
        [for (final body in _bodies(rig)) (body! as Map)['stars']],
        [2, 3],
      );
    });

    test(
      'should_send_only_the_improved_level_when_another_is_unchanged',
      () async {
        // Arrange
        final rig = await loggedIn((_) async => emptyResponse(201));
        final gateway = gatewayOf(rig);
        await mustSucceed(
          gateway.submit(
            _levels(_sort, {
              'hexa-sort-01': _won(points: 100),
              'hexa-sort-02': _won(points: 200),
            }),
          ),
        );

        // Act
        final result = await gateway.submit(
          _levels(_sort, {
            'hexa-sort-01': _won(points: 100),
            'hexa-sort-02': _won(points: 250),
          }),
        );

        // Assert
        expect(result.isSuccess, isTrue);
        expect(rig.sent, hasLength(3));
        expect(bodyOf(rig.sent.last), containsPair('levelId', 'hexa-sort-02'));
        expect(bodyOf(rig.sent.last), containsPair('score', 250));
      },
    );

    test(
      'should_send_stars_zero_once_when_a_completed_fit_level_has_none',
      () async {
        // Arrange
        final rig = await loggedIn((_) async => emptyResponse(201));
        final gateway = gatewayOf(rig);
        final progress = _levels(_fit, {'hexa-fit-01': _won(stars: 0)});

        // Act
        await mustSucceed(gateway.submit(progress));
        await mustSucceed(gateway.submit(progress));

        // Assert
        expect(_bodies(rig), [
          {
            'gameId': 'hexa-fit',
            'levelId': 'hexa-fit-01',
            'outcome': 'victory',
            'stars': 0,
          },
        ]);
      },
    );

    test('should_not_resend_after_restart_when_ledger_was_saved', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      await mustSucceed(gatewayOf(rig).submit(_endless(_lines, 120)));
      final restarted = gatewayOf(rig);

      // Act
      final result = await restarted.submit(_endless(_lines, 120));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent, hasLength(1));
      expect(jsonDecode(device.texts['submitted.hexa-lines']!), {'*': 120});
    });

    test(
      'should_keep_one_ledger_for_each_game_when_several_are_sent',
      () async {
        // Arrange
        final rig = await loggedIn((_) async => emptyResponse(201));
        final gateway = gatewayOf(rig);

        // Act
        await mustSucceed(gateway.submit(_endless(_lines, 120)));
        await mustSucceed(gateway.submit(_fitProgress()));

        // Assert
        expect(
          device.texts.keys,
          unorderedEquals(['submitted.hexa-lines', 'submitted.hexa-fit']),
        );
        expect(jsonDecode(device.texts['submitted.hexa-fit']!), {
          'hexa-fit-01': 2,
        });
      },
    );

    test('should_not_mark_as_sent_when_the_send_fails', () async {
      // Arrange
      var answers = 0;
      final rig = await loggedIn((_) async {
        answers++;
        if (answers == 1) {
          throw const FormatException('connection lost');
        }
        return emptyResponse(201);
      });
      final gateway = gatewayOf(rig);

      // Act
      final failed = await gateway.submit(_endless(_lines, 120));
      final ledgerAfterFailure = Map<String, String>.of(device.texts);
      final retried = await gateway.submit(_endless(_lines, 120));

      // Assert
      expect(errorOf(failed), AdapterErrors.networkUnavailable);
      expect(ledgerAfterFailure, isEmpty);
      expect(retried.isSuccess, isTrue);
      expect(rig.sent, hasLength(2));
    });

    test(
      'should_stop_and_keep_the_earlier_ones_when_the_connection_is_lost',
      () async {
        // Arrange
        var answers = 0;
        final rig = await loggedIn((_) async {
          answers++;
          if (answers == 2) {
            throw const FormatException('connection lost');
          }
          return emptyResponse(201);
        });
        final gateway = gatewayOf(rig);
        final progress = _levels(_sort, {
          'hexa-sort-01': _won(points: 1),
          'hexa-sort-02': _won(points: 2),
          'hexa-sort-03': _won(points: 3),
        });

        // Act
        final result = await gateway.submit(progress);

        // Assert
        expect(errorOf(result), AdapterErrors.networkUnavailable);
        expect(rig.sent, hasLength(2));
        expect(jsonDecode(device.texts['submitted.hexa-sort']!), {
          'hexa-sort-01': 1,
        });
      },
    );

    test('should_send_again_when_the_ledger_cannot_be_read', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);
      await mustSucceed(gateway.submit(_endless(_lines, 120)));
      device.corruptAll('not json');

      // Act
      final result = await gateway.submit(_endless(_lines, 120));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent, hasLength(2));
    });

    test(
      'should_ignore_ledger_values_that_are_not_numbers_when_reading',
      () async {
        // Arrange
        final rig = await loggedIn((_) async => emptyResponse(201));
        final gateway = gatewayOf(rig);
        device.texts['submitted.hexa-lines'] = jsonEncode({'*': 'many'});

        // Act
        final result = await gateway.submit(_endless(_lines, 120));

        // Assert
        expect(result.isSuccess, isTrue);
        expect(rig.sent, hasLength(1));
      },
    );

    test('should_send_again_when_the_device_cannot_read', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);
      await mustSucceed(gateway.submit(_endless(_lines, 120)));
      device.failReads = true;

      // Act
      final result = await gateway.submit(_endless(_lines, 120));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent, hasLength(2));
    });

    test(
      'should_answer_storage_failure_when_the_ledger_cannot_be_saved',
      () async {
        // Arrange
        final rig = await loggedIn((_) async => emptyResponse(201));
        final gateway = gatewayOf(rig);
        device.failWrites = true;

        // Act
        final result = await gateway.submit(_endless(_lines, 120));

        // Assert
        expect(errorOf(result), const AppError.storageUnavailable());
      },
    );
  });

  group('HttpLeaderboardGateway overlapping submits', () {
    test('should_send_each_result_once_when_two_submits_overlap', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);

      // Act
      final results = await Future.wait([
        gateway.submit(_endless(_lines, 120)),
        gateway.submit(_endless(_lines, 120)),
      ]);

      // Assert
      expect(results.every((result) => result.isSuccess), isTrue);
      expect(rig.sent, hasLength(1));
    });

    test('should_keep_every_result_when_submits_of_a_game_overlap', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);

      // Act
      await Future.wait([
        gateway.submit(_levels(_sort, {'hexa-sort-01': _won(points: 1)})),
        gateway.submit(_levels(_sort, {'hexa-sort-02': _won(points: 2)})),
      ]);

      // Assert
      expect(jsonDecode(device.texts['submitted.hexa-sort']!), {
        'hexa-sort-01': 1,
        'hexa-sort-02': 2,
      });
    });

    test('should_run_the_next_submit_when_the_one_before_fails', () async {
      // Arrange
      var answers = 0;
      final rig = await loggedIn((_) async {
        answers++;
        return answers == 1
            ? errorResponse(500, 'internal')
            : emptyResponse(201);
      });
      final gateway = gatewayOf(rig);

      // Act
      final results = await Future.wait([
        gateway.submit(_endless(_lines, 120)),
        gateway.submit(_endless(_merge, 64)),
      ]);

      // Assert
      expect(errorOf(results.first).code, 'internal');
      expect(results.last.isSuccess, isTrue);
      expect(device.texts.keys, ['submitted.hexa-merge']);
    });
  });

  group('HttpLeaderboardGateway ranges', () {
    test('should_send_the_biggest_score_when_the_score_is_over_it', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);

      // Act
      final result = await gateway.submit(
        _endless(_lines, ApiLimits.maxPoints + 5),
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(
        bodyOf(rig.sent.single),
        containsPair('score', ApiLimits.maxPoints),
      );
      expect(jsonDecode(device.texts['submitted.hexa-lines']!), {
        '*': ApiLimits.maxPoints,
      });
    });

    test('should_send_zero_points_when_the_score_is_negative', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);

      // Act
      final result = await gateway.submit(_endless(_lines, -4));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(bodyOf(rig.sent.single), containsPair('score', 0));
    });

    test('should_send_3_stars_when_a_level_has_more', () async {
      // Arrange
      final rig = await loggedIn((_) async => emptyResponse(201));
      final gateway = gatewayOf(rig);

      // Act
      final result = await gateway.submit(_fitProgress(stars: 9));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(bodyOf(rig.sent.single), containsPair('stars', 3));
    });
  });

  group('HttpLeaderboardGateway rejected results', () {
    test('should_send_the_other_levels_when_one_result_is_rejected', () async {
      // Arrange
      final rig = await loggedIn((request) async {
        final body = bodyOf(request)! as Map<String, Object?>;
        return body['levelId'] == 'hexa-sort-01'
            ? errorResponse(422, 'result-rejected')
            : emptyResponse(201);
      });
      final gateway = gatewayOf(rig);
      final progress = _levels(_sort, {
        'hexa-sort-01': _won(points: 1),
        'hexa-sort-02': _won(points: 2),
      });

      // Act
      final result = await gateway.submit(progress);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent, hasLength(2));
      expect(jsonDecode(device.texts['submitted.hexa-sort']!), {
        'hexa-sort-02': 2,
      });
    });

    test('should_not_record_a_rejected_result_when_it_is_skipped', () async {
      // Arrange
      final rig = await loggedIn(
        (_) async => errorResponse(422, 'result-rejected'),
      );
      final gateway = gatewayOf(rig);

      // Act
      final first = await gateway.submit(_endless(_lines, 120));
      final second = await gateway.submit(_endless(_lines, 120));

      // Assert
      expect(first.isSuccess, isTrue);
      expect(second.isSuccess, isTrue);
      expect(rig.sent, hasLength(2));
      expect(device.texts, isEmpty);
    });

    test(
      'should_skip_the_result_without_recording_it_when_the_request_is_invalid',
      () async {
        // Arrange
        final rig = await loggedIn(
          (_) async => errorResponse(400, 'validation-failed'),
        );
        final gateway = gatewayOf(rig);

        // Act
        final result = await gateway.submit(_fitProgress());

        // Assert
        expect(result.isSuccess, isTrue);
        expect(rig.sent, hasLength(1));
        expect(device.texts, isEmpty);
      },
    );

    test(
      'should_skip_the_result_without_recording_it_when_the_level_is_unknown',
      () async {
        // Arrange
        final rig = await loggedIn(
          (_) async => errorResponse(404, 'level-not-found'),
        );
        final gateway = gatewayOf(rig);

        // Act
        final result = await gateway.submit(_fitProgress());

        // Assert
        expect(result.isSuccess, isTrue);
        expect(rig.sent, hasLength(1));
        expect(device.texts, isEmpty);
      },
    );

    test(
      'should_skip_the_result_without_recording_it_when_the_game_is_unknown',
      () async {
        // Arrange
        final rig = await loggedIn(
          (_) async => errorResponse(404, 'unknown-game'),
        );
        final gateway = gatewayOf(rig);

        // Act
        final result = await gateway.submit(_fitProgress());

        // Assert
        expect(result.isSuccess, isTrue);
        expect(rig.sent, hasLength(1));
        expect(device.texts, isEmpty);
      },
    );

    test(
      'should_stop_and_keep_the_earlier_ones_when_the_session_ends',
      () async {
        // Arrange
        final rig = await loggedIn((request) async {
          final isFirst =
              request.url.path.endsWith('/results') &&
              (bodyOf(request)! as Map<String, Object?>)['levelId'] ==
                  'hexa-sort-01';
          return isFirst
              ? emptyResponse(201)
              : errorResponse(401, 'unauthenticated');
        });
        final gateway = gatewayOf(rig);
        final progress = _levels(_sort, {
          'hexa-sort-01': _won(points: 1),
          'hexa-sort-02': _won(points: 2),
          'hexa-sort-03': _won(points: 3),
        });

        // Act
        final result = await gateway.submit(progress);

        // Assert
        expect(errorOf(result), AdapterErrors.unauthenticated);
        expect(
          [for (final request in rig.sent) request.url.path],
          [
            '/leaderboards/hexa-sort/results',
            '/leaderboards/hexa-sort/results',
            '/auth/refresh',
          ],
        );
        expect(jsonDecode(device.texts['submitted.hexa-sort']!), {
          'hexa-sort-01': 1,
        });
      },
    );

    test('should_stop_when_the_server_fails_with_an_internal_error', () async {
      // Arrange
      final rig = await loggedIn((_) async => errorResponse(500, 'internal'));
      final gateway = gatewayOf(rig);
      final progress = _levels(_sort, {
        'hexa-sort-01': _won(points: 1),
        'hexa-sort-02': _won(points: 2),
      });

      // Act
      final result = await gateway.submit(progress);

      // Assert
      expect(errorOf(result).code, 'internal');
      expect(rig.sent, hasLength(1));
    });

    test('should_sync_later_games_when_one_result_is_rejected', () async {
      // Arrange
      final rig = await loggedIn((request) async {
        final body = bodyOf(request)! as Map<String, Object?>;
        return body['gameId'] == 'hexa-fit'
            ? errorResponse(422, 'result-rejected')
            : emptyResponse(201);
      });
      final progress = LocalProgressRepository(device);
      await mustSucceed(progress.save(_fitProgress()));
      await mustSucceed(progress.save(_endless(_lines, 120)));
      final sync = SyncLeaderboardUseCase(progress, gatewayOf(rig));

      // Act
      final result = await sync.execute(const SyncLeaderboard());

      // Assert
      expect(result.isSuccess, isTrue);
      expect([
        for (final body in _bodies(rig)) (body! as Map)['gameId'],
      ], unorderedEquals(['hexa-fit', 'hexa-lines']));
    });
  });

  group('HttpLeaderboardGateway top', () {
    test('should_map_score_when_entries_have_points', () async {
      // Arrange
      final rig = ApiRig(
        (_) async => jsonResponse(200, [
          {'rank': 1, 'player': 'ana_01', 'score': 320, 'stars': null},
          {'rank': 2, 'player': 'bob_02', 'score': 250, 'stars': null},
        ]),
      );
      final gateway = gatewayOf(rig);

      // Act
      final entries = valueOf(
        await gateway.top(_sort, const Optional.empty(), 10),
      );

      // Assert
      expect(entries, const [
        LeaderboardEntry(rank: 1, player: 'ana_01', score: 320),
        LeaderboardEntry(rank: 2, player: 'bob_02', score: 250),
      ]);
    });

    test('should_map_stars_to_the_value_when_score_is_null', () async {
      // Arrange
      final rig = ApiRig(
        (_) async => jsonResponse(200, [
          {'rank': 1, 'player': 'ana_01', 'score': null, 'stars': 3},
        ]),
      );
      final gateway = gatewayOf(rig);

      // Act
      final entries = valueOf(
        await gateway.top(_fit, const Optional.empty(), 10),
      );

      // Assert
      expect(entries, const [
        LeaderboardEntry(rank: 1, player: 'ana_01', score: 3),
      ]);
    });

    test('should_map_a_score_of_zero_when_stars_are_null', () async {
      // Arrange
      final rig = ApiRig(
        (_) async => jsonResponse(200, [
          {'rank': 1, 'player': 'ana_01', 'score': 0, 'stars': null},
        ]),
      );
      final gateway = gatewayOf(rig);

      // Act
      final entries = valueOf(
        await gateway.top(_lines, const Optional.empty(), 10),
      );

      // Assert
      expect(entries.single.score, 0);
    });

    test('should_ask_without_token_for_the_level_and_the_limit', () async {
      // Arrange
      final rig = await loggedIn((_) async => jsonResponse(200, <Object>[]));
      final gateway = gatewayOf(rig);

      // Act
      final entries = valueOf(
        await gateway.top(_fit, const Optional.of(LevelId('hexa-fit-01')), 5),
      );

      // Assert
      expect(entries, isEmpty);
      expect(rig.sent.single.method, 'GET');
      expect(rig.sent.single.url.path, '/leaderboards/hexa-fit');
      expect(rig.sent.single.url.queryParameters, {
        'limit': '5',
        'levelId': 'hexa-fit-01',
      });
      expect(rig.sent.single.headers.containsKey('authorization'), isFalse);
    });

    test(
      'should_leave_out_the_level_when_the_board_is_the_overall_one',
      () async {
        // Arrange
        final rig = ApiRig((_) async => jsonResponse(200, <Object>[]));
        final gateway = gatewayOf(rig);

        // Act
        final result = await gateway.top(_lines, const Optional.empty(), 10);

        // Assert
        expect(result.isSuccess, isTrue);
        expect(rig.sent.single.url.queryParameters, {'limit': '10'});
      },
    );

    test('should_keep_the_limit_in_the_range_of_the_api_when_asking', () async {
      // Arrange
      final rig = ApiRig((_) async => jsonResponse(200, <Object>[]));
      final gateway = gatewayOf(rig);

      // Act
      final tooMany = await gateway.top(_lines, const Optional.empty(), 500);
      final none = await gateway.top(_lines, const Optional.empty(), 0);

      // Assert
      expect(tooMany.isSuccess, isTrue);
      expect(none.isSuccess, isTrue);
      expect(
        [for (final r in rig.sent) r.url.queryParameters['limit']],
        ['100', '1'],
      );
    });

    test('should_answer_invalid_response_when_an_entry_has_no_value', () async {
      // Arrange
      final rig = ApiRig(
        (_) async => jsonResponse(200, [
          {'rank': 1, 'player': 'ana_01', 'score': null, 'stars': null},
        ]),
      );
      final gateway = gatewayOf(rig);

      // Act
      final result = await gateway.top(_fit, const Optional.empty(), 10);

      // Assert
      expect(errorOf(result), AdapterErrors.invalidResponse);
    });

    test(
      'should_answer_invalid_response_when_the_body_is_not_a_list',
      () async {
        // Arrange
        final rig = ApiRig((_) async => jsonResponse(200, {'rank': 1}));
        final gateway = gatewayOf(rig);

        // Act
        final result = await gateway.top(_fit, const Optional.empty(), 10);

        // Assert
        expect(errorOf(result), AdapterErrors.invalidResponse);
      },
    );

    test(
      'should_answer_invalid_response_when_a_value_has_the_wrong_type',
      () async {
        // Arrange
        final rig = ApiRig(
          (_) async => jsonResponse(200, [
            {'rank': 1, 'player': 'ana_01', 'score': 'many', 'stars': 2},
          ]),
        );
        final gateway = gatewayOf(rig);

        // Act
        final result = await gateway.top(_fit, const Optional.empty(), 10);

        // Assert
        expect(errorOf(result), AdapterErrors.invalidResponse);
      },
    );

    test('should_answer_server_code_when_the_game_is_unknown', () async {
      // Arrange
      final rig = ApiRig((_) async => errorResponse(404, 'unknown-game'));
      final gateway = gatewayOf(rig);

      // Act
      final result = await gateway.top(
        const GameId('hexa-foo'),
        const Optional.empty(),
        10,
      );

      // Assert
      expect(errorOf(result).code, 'unknown-game');
    });
  });
}
