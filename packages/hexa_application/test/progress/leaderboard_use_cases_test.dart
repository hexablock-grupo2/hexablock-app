import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_game_ports.dart';
import '../support/fake_server_ports.dart';
import '../support/result_reading.dart';

void main() {
  const lines = GameId('lines');
  const merge = GameId('merge');
  const sort = GameId('sort');
  const offline = AppError('network-unavailable', 'offline');

  PlayerProgress withBest(GameId game, int points) =>
      PlayerProgress.empty(game).withBestScore(Score(points));

  group('SyncLeaderboardUseCase', () {
    late InMemoryProgressRepository local;
    late StubLeaderboardGateway leaderboard;
    late SyncLeaderboardUseCase sync;

    setUp(() {
      local = InMemoryProgressRepository();
      leaderboard = StubLeaderboardGateway();
      sync = SyncLeaderboardUseCase(local, leaderboard);
    });

    test('should_submit_each_game_progress_when_syncing', () async {
      // Arrange
      local.saved[lines] = withBest(lines, 100);
      local.saved[merge] = withBest(merge, 200);

      // Act
      final result = await sync.execute(const SyncLeaderboard());

      // Assert
      expect(result.isSuccess, isTrue);
      expect(leaderboard.submitted.map((progress) => progress.gameId), [
        lines,
        merge,
      ]);
    });

    test('should_succeed_without_submitting_when_nothing_was_played', () async {
      // Arrange

      // Act
      final result = await sync.execute(const SyncLeaderboard());

      // Assert
      expect(result.isSuccess, isTrue);
      expect(leaderboard.submitted, isEmpty);
    });

    test('should_stop_at_the_first_failure_when_a_submission_fails', () async {
      // Arrange
      local.saved[lines] = withBest(lines, 100);
      local.saved[merge] = withBest(merge, 200);
      local.saved[sort] = withBest(sort, 300);
      leaderboard.submitFailureFor = merge;

      // Act
      final result = await sync.execute(const SyncLeaderboard());

      // Assert
      expect(errorOf(result), leaderboard.submitFailure);
      expect(leaderboard.submitted.map((progress) => progress.gameId), [lines]);
    });

    test(
      'should_fail_without_submitting_when_progress_is_unreadable',
      () async {
        // Arrange
        local.loadAllFailure = const AppError('unreadable-data', 'broken');

        // Act
        final result = await sync.execute(const SyncLeaderboard());

        // Assert
        expect(errorOf(result).code, 'unreadable-data');
        expect(leaderboard.submitted, isEmpty);
      },
    );
  });

  group('GetLeaderboardUseCase', () {
    test('should_answer_gateway_entries_when_leaderboard_is_read', () async {
      // Arrange
      final leaderboard = StubLeaderboardGateway()
        ..entries = const [
          LeaderboardEntry(rank: 1, player: 'ana', score: 900),
          LeaderboardEntry(rank: 2, player: 'leo', score: 800),
        ];
      final query = GetLeaderboardUseCase(leaderboard);

      // Act
      final result = await query.execute(
        const GetLeaderboard(gameId: lines, level: Optional.empty(), limit: 10),
      );

      // Assert
      expect(valueOf(result), leaderboard.entries);
    });

    test(
      'should_ask_for_the_game_level_and_limit_when_leaderboard_is_read',
      () async {
        // Arrange
        final leaderboard = StubLeaderboardGateway();
        final query = GetLeaderboardUseCase(leaderboard);

        // Act
        final result = await query.execute(
          const GetLeaderboard(
            gameId: sort,
            level: Optional.of(LevelId('level-4')),
            limit: 5,
          ),
        );

        // Assert
        expect(result.isSuccess, isTrue);
        expect(leaderboard.lastGame, sort);
        expect(leaderboard.lastLevel, const Optional.of(LevelId('level-4')));
        expect(leaderboard.lastLimit, 5);
      },
    );

    test(
      'should_fail_with_gateway_error_when_network_is_unavailable',
      () async {
        // Arrange
        final leaderboard = StubLeaderboardGateway()..topFailure = offline;
        final query = GetLeaderboardUseCase(leaderboard);

        // Act
        final result = await query.execute(
          const GetLeaderboard(
            gameId: lines,
            level: Optional.empty(),
            limit: 10,
          ),
        );

        // Assert
        expect(errorOf(result), offline);
      },
    );
  });
}
