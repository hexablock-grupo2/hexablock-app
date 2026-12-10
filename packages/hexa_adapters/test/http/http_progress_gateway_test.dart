import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../support/api_rig.dart';
import '../support/expect_unreadable.dart';

PlayerProgress _lines(int points) =>
    PlayerProgress.empty(const GameId('hexa-lines'))
        .withBestScore(Score(points));

PlayerProgress _fit() => PlayerProgress.empty(const GameId('hexa-fit'))
    .withLevel(
      const LevelId('hexa-fit-01'),
      const LevelProgress(
        completed: true,
        best: Optional.of(Score(1500)),
        stars: 2,
      ),
    )
    .withLevel(
      const LevelId('hexa-fit-02'),
      const LevelProgress(completed: false, best: Optional.empty(), stars: 0),
    );

PlayerProgress _sort() => PlayerProgress.empty(const GameId('hexa-sort'))
    .withLevel(
      const LevelId('hexa-sort-01'),
      const LevelProgress(
        completed: true,
        best: Optional.of(Score(320)),
        stars: 0,
      ),
    );

Object? _pushedBody(ApiRig rig) => bodyOf(rig.sent.single);

void main() {
  group('HttpProgressGateway pull', () {
    test('should_read_every_game_when_server_answers_the_list', () async {
      // Arrange
      final rig = ApiRig(
        (_) async => jsonResponse(200, [
          {'gameId': 'hexa-lines', 'bestScore': 120, 'levels': <Object>[]},
          {
            'gameId': 'hexa-fit',
            'bestScore': null,
            'levels': [
              {
                'levelId': 'hexa-fit-01',
                'completed': true,
                'best': null,
                'stars': 3,
              },
            ],
          },
        ]),
      );
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final all = valueOf(await gateway.pull());

      // Assert
      expect(all, hasLength(2));
      expect(all[0].gameId, const GameId('hexa-lines'));
      expect(all[0].bestScore, const Optional.of(Score(120)));
      expect(all[1].bestScore, const Optional<Score>.empty());
      expect(
        all[1].levelProgress(const LevelId('hexa-fit-01')),
        const Optional.of(
          LevelProgress(completed: true, best: Optional.empty(), stars: 3),
        ),
      );
    });

    test('should_send_the_access_token_when_pulling', () async {
      // Arrange
      final rig = ApiRig((_) async => jsonResponse(200, <Object>[]));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final all = valueOf(await gateway.pull());

      // Assert
      expect(all, isEmpty);
      expect(rig.sent.single.method, 'GET');
      expect(rig.sent.single.url.path, '/progress');
      expect(
        rig.sent.single.headers['authorization'],
        'Bearer ${ApiRig.accessToken}',
      );
    });

    test(
      'should_answer_unauthenticated_without_sending_when_no_tokens',
      () async {
        // Arrange
        final rig = ApiRig((_) async => jsonResponse(200, <Object>[]));
        final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

        // Act
        final result = await gateway.pull();

        // Assert
        expect(errorOf(result), AdapterErrors.unauthenticated);
        expect(rig.sent, isEmpty);
      },
    );

    test('should_answer_invalid_response_when_body_is_not_a_list', () async {
      // Arrange
      final rig = ApiRig((_) async => jsonResponse(200, {'gameId': 'x'}));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.pull();

      // Assert
      expect(errorOf(result), AdapterErrors.invalidResponse);
    });

    test('should_answer_invalid_response_when_body_is_empty', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(200));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.pull();

      // Assert
      expect(errorOf(result), AdapterErrors.invalidResponse);
    });

    test(
      'should_answer_invalid_response_when_an_entry_is_not_an_object',
      () async {
        // Arrange
        final rig = ApiRig((_) async => jsonResponse(200, [42]));
        await rig.logIn();
        final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

        // Act
        final result = await gateway.pull();

        // Assert
        expect(errorOf(result), AdapterErrors.invalidResponse);
      },
    );

    test(
      'should_answer_invalid_response_when_an_entry_has_no_levels',
      () async {
        // Arrange
        final rig = ApiRig(
          (_) async => jsonResponse(200, [
            {'gameId': 'hexa-lines', 'bestScore': 1},
          ]),
        );
        await rig.logIn();
        final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

        // Act
        final result = await gateway.pull();

        // Assert
        expect(errorOf(result), AdapterErrors.invalidResponse);
      },
    );
  });

  group('HttpProgressGateway push with something the server refuses', () {
    /// A server that knows `hexa-lines`, and `hexa-fit` with its level 1.
    Future<http.Response> picky(http.Request request) async {
      for (final entry in bodyOf(request)! as List<dynamic>) {
        final game = entry as JsonMap;
        if (!{'hexa-lines', 'hexa-fit'}.contains(game['gameId'])) {
          return errorResponse(404, 'unknown-game');
        }
        for (final level in game['levels'] as List<dynamic>) {
          if ((level as JsonMap)['levelId'] != 'hexa-fit-01') {
            return errorResponse(400, 'validation-failed');
          }
        }
      }
      return emptyResponse(204);
    }

    /// The bodies of the pushes that `picky` accepted.
    Future<List<Object?>> acceptedBy(ApiRig rig) async => [
      for (final request in rig.sent)
        if ((await picky(request)).statusCode == 204) bodyOf(request),
    ];

    const fitLevel1 = {
      'gameId': 'hexa-fit',
      'levels': [
        {'levelId': 'hexa-fit-01', 'completed': true, 'best': 1500, 'stars': 2},
      ],
    };
    const lines120 = {
      'gameId': 'hexa-lines',
      'bestScore': 120,
      'levels': <Object>[],
    };

    test(
      'should_save_the_rest_when_the_server_does_not_know_a_level',
      () async {
        // Arrange
        final rig = ApiRig(picky);
        await rig.logIn();
        final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

        // Act
        final result = await gateway.push([_fit(), _lines(120)]);

        // Assert
        expect(result.isSuccess, isTrue);
        expect(await acceptedBy(rig), [
          [fitLevel1],
          [lines120],
        ]);
      },
    );

    test('should_save_the_rest_when_the_server_does_not_know_a_game', () async {
      // Arrange
      final rig = ApiRig(picky);
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push([_sort(), _lines(120)]);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(await acceptedBy(rig), [
        [lines120],
      ]);
    });

    test('should_save_the_best_score_when_every_level_is_refused', () async {
      // Arrange
      final rig = ApiRig(picky);
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);
      final progress = _lines(120).withLevel(
        const LevelId('hexa-lines-01'),
        const LevelProgress(completed: true, best: Optional.empty(), stars: 0),
      );

      // Act
      final result = await gateway.push([progress]);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(await acceptedBy(rig), [
        [lines120],
      ]);
    });

    test('should_send_once_when_nothing_is_refused', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push([_fit(), _lines(120)]);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent, hasLength(1));
    });

    test('should_not_send_in_parts_when_the_server_fails', () async {
      // Arrange
      final rig = ApiRig((_) async => errorResponse(500, 'internal'));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push([_fit(), _lines(120)]);

      // Assert
      expect(errorOf(result).code, 'internal');
      expect(rig.sent, hasLength(1));
    });

    test('should_stop_when_the_connection_is_lost_between_parts', () async {
      // Arrange
      var answers = 0;
      final rig = ApiRig((_) async {
        answers++;
        return answers == 1
            ? errorResponse(400, 'validation-failed')
            : throw const FormatException('connection lost');
      });
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push([_fit(), _lines(120)]);

      // Assert
      expect(errorOf(result), AdapterErrors.networkUnavailable);
      expect(rig.sent, hasLength(2));
    });
  });

  group('HttpProgressGateway of another owner', () {
    const bob = ProgressOwner.account('id-bob', isFirst: false);

    test('should_not_pull_when_another_account_is_logged_in', () async {
      // Arrange
      final rig = ApiRig((_) async => jsonResponse(200, <Object>[]));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: bob);

      // Act
      final result = await gateway.pull();

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(rig.sent, isEmpty);
    });

    test('should_not_push_when_the_owner_is_the_guest', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(
        rig.api,
        owner: const ProgressOwner.guest(),
      );

      // Act
      final result = await gateway.push([_lines(120)]);

      // Assert
      expect(errorOf(result), AdapterErrors.unauthenticated);
      expect(rig.sent, isEmpty);
    });
  });

  group('HttpProgressGateway push', () {
    test('should_succeed_when_server_answers_204_without_body', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push([_lines(120)]);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(rig.sent.single.method, 'PUT');
      expect(rig.sent.single.url.path, '/progress');
      expect(
        rig.sent.single.headers['authorization'],
        'Bearer ${ApiRig.accessToken}',
      );
    });

    test('should_send_an_empty_level_list_when_game_has_no_levels', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push([_lines(120)]);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(_pushedBody(rig), [
        {'gameId': 'hexa-lines', 'bestScore': 120, 'levels': <Object>[]},
      ]);
    });

    test('should_send_stars_and_the_local_points_when_fit_progress', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push([_fit()]);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(_pushedBody(rig), [
        {
          'gameId': 'hexa-fit',
          'levels': [
            {
              'levelId': 'hexa-fit-01',
              'completed': true,
              'best': 1500,
              'stars': 2,
            },
            {'levelId': 'hexa-fit-02', 'completed': false, 'stars': 0},
          ],
        },
      ]);
    });

    test('should_send_stars_zero_and_points_when_sort_progress', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push([_sort()]);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(_pushedBody(rig), [
        {
          'gameId': 'hexa-sort',
          'levels': [
            {
              'levelId': 'hexa-sort-01',
              'completed': true,
              'best': 320,
              'stars': 0,
            },
          ],
        },
      ]);
    });

    test('should_send_an_empty_array_when_there_is_no_progress', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push(const []);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(_pushedBody(rig), <Object>[]);
    });

    test('should_bring_stars_and_points_into_range_when_pushing', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);
      final wild = PlayerProgress.empty(const GameId('hexa-sort'))
          .withBestScore(const Score(ApiLimits.maxPoints + 5))
          .withLevel(
            const LevelId('hexa-sort-01'),
            const LevelProgress(
              completed: true,
              best: Optional.of(Score(-4)),
              stars: 9,
            ),
          );

      // Act
      final result = await gateway.push([wild]);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(_pushedBody(rig), [
        {
          'gameId': 'hexa-sort',
          'bestScore': ApiLimits.maxPoints,
          'levels': [
            {
              'levelId': 'hexa-sort-01',
              'completed': true,
              'best': 0,
              'stars': 3,
            },
          ],
        },
      ]);
    });

    test('should_send_one_entry_per_game_when_a_game_is_repeated', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push([_lines(120), _lines(300)]);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(_pushedBody(rig), [
        {'gameId': 'hexa-lines', 'bestScore': 300, 'levels': <Object>[]},
      ]);
    });

    test('should_cut_the_levels_at_100_when_a_game_has_more', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);
      var many = PlayerProgress.empty(const GameId('hexa-sort'));
      for (var number = 0; number < 120; number++) {
        many = many.withLevel(
          LevelId('hexa-sort-${number.toString().padLeft(3, '0')}'),
          const LevelProgress(
            completed: true,
            best: Optional.of(Score(1)),
            stars: 0,
          ),
        );
      }

      // Act
      final result = await gateway.push([many]);

      // Assert
      expect(result.isSuccess, isTrue);
      final entries = _pushedBody(rig)! as List<Object?>;
      final levels =
          (entries.single! as Map<String, Object?>)['levels']! as List<Object?>;
      expect(levels, hasLength(HttpProgressGateway.maxLevels));
    });

    test('should_cut_the_games_at_16_when_more_are_given', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(204));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);
      final games = [
        for (var number = 0; number < 20; number++)
          PlayerProgress.empty(GameId('game-$number')),
      ];

      // Act
      final result = await gateway.push(games);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(_pushedBody(rig)! as List<Object?>, hasLength(16));
    });

    test('should_answer_server_code_when_push_is_rejected', () async {
      // Arrange
      final rig = ApiRig((_) async => errorResponse(400, 'validation-failed'));
      await rig.logIn();
      final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

      // Act
      final result = await gateway.push([_fit()]);

      // Assert
      expect(errorOf(result).code, 'validation-failed');
    });

    test(
      'should_answer_unauthenticated_without_sending_when_no_tokens',
      () async {
        // Arrange
        final rig = ApiRig((_) async => emptyResponse(204));
        final gateway = HttpProgressGateway(rig.api, owner: ApiRig.owner);

        // Act
        final result = await gateway.push([_lines(1)]);

        // Assert
        expect(errorOf(result), AdapterErrors.unauthenticated);
        expect(rig.sent, isEmpty);
      },
    );
  });
}
