import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_game_ports.dart';
import '../support/fake_server_ports.dart';
import '../support/result_reading.dart';

void main() {
  const lines = GameId('lines');
  const fit = GameId('fit');
  const level1 = LevelId('level-1');
  const level2 = LevelId('level-2');
  const offline = AppError('network-unavailable', 'offline');
  const broken = AppError('unreadable-data', 'broken');

  PlayerProgress withBest(GameId game, int points) =>
      PlayerProgress.empty(game).withBestScore(Score(points));

  LevelProgress won(int points, int stars) => LevelProgress(
    completed: true,
    best: Optional.of(Score(points)),
    stars: stars,
  );

  late InMemoryProgressRepository local;
  late StubRemoteProgressGateway remote;
  late SyncProgressUseCase sync;

  setUp(() {
    local = InMemoryProgressRepository();
    remote = StubRemoteProgressGateway();
    sync = SyncProgressUseCase(local, remote);
  });

  group('SyncProgressUseCase', () {
    test('should_keep_best_of_local_and_remote_when_syncing', () async {
      // Arrange
      local.saved[lines] = withBest(lines, 100);
      local.saved[fit] = PlayerProgress.empty(fit)
          .withLevel(level1, won(1200, 1));
      remote.remote = [
        withBest(lines, 300),
        PlayerProgress.empty(fit)
            .withLevel(level1, won(1000, 3))
            .withLevel(level2, won(900, 2)),
      ];

      // Act
      final result = await sync.execute(const SyncProgress());

      // Assert
      expect(result.isSuccess, isTrue);
      expect(local.saved[lines]!.bestScore, const Optional.of(Score(300)));
      expect(
        local.saved[fit]!.levelProgress(level1),
        const Optional.of(
          LevelProgress(
            completed: true,
            best: Optional.of(Score(1200)),
            stars: 3,
          ),
        ),
      );
      expect(local.saved[fit]!.levelProgress(level2).isPresent, isTrue);
      expect(remote.pushed.map((p) => p.gameId), unorderedEquals([lines, fit]));
    });

    test(
      'should_leave_the_same_progress_in_both_places_when_syncing',
      () async {
        // Arrange
        local.saved[lines] = withBest(lines, 500);
        remote.remote = [withBest(lines, 200)];

        // Act
        final result = await sync.execute(const SyncProgress());

        // Assert
        expect(result.isSuccess, isTrue);
        expect(remote.pushed.single.bestScore, const Optional.of(Score(500)));
        expect(local.saved[lines]!.bestScore, const Optional.of(Score(500)));
      },
    );

    test('should_bring_the_game_down_when_only_the_account_has_it', () async {
      // Arrange
      remote.remote = [withBest(lines, 700)];

      // Act
      final result = await sync.execute(const SyncProgress());

      // Assert
      expect(result.isSuccess, isTrue);
      expect(local.saved[lines]!.bestScore, const Optional.of(Score(700)));
    });

    test('should_send_the_game_up_when_only_the_device_has_it', () async {
      // Arrange
      local.saved[lines] = withBest(lines, 700);

      // Act
      final result = await sync.execute(const SyncProgress());

      // Assert
      expect(result.isSuccess, isTrue);
      expect(remote.pushed.single.bestScore, const Optional.of(Score(700)));
    });

    test('should_change_nothing_when_syncing_twice', () async {
      // Arrange
      local.saved[lines] = withBest(lines, 100);
      remote.remote = [withBest(lines, 300)];
      await mustSucceed(sync.execute(const SyncProgress()));

      // Act
      final result = await sync.execute(const SyncProgress());

      // Assert
      expect(result.isSuccess, isTrue);
      expect(local.saved[lines]!.bestScore, const Optional.of(Score(300)));
      expect(remote.pushed.single.bestScore, const Optional.of(Score(300)));
    });

    test('should_save_locally_when_sending_to_the_account_fails', () async {
      // Arrange
      local.saved[lines] = withBest(lines, 100);
      remote.remote = [withBest(lines, 300)];
      remote.pushFailure = offline;

      // Act
      final result = await sync.execute(const SyncProgress());

      // Assert
      expect(errorOf(result), offline);
      expect(local.saved[lines]!.bestScore, const Optional.of(Score(300)));
    });

    test('should_keep_local_progress_when_network_is_unavailable', () async {
      // Arrange
      local.saved[lines] = withBest(lines, 100);
      remote.pullFailure = offline;

      // Act
      final result = await sync.execute(const SyncProgress());

      // Assert
      expect(errorOf(result), offline);
      expect(local.saved[lines]!.bestScore, const Optional.of(Score(100)));
      expect(remote.pushed, isEmpty);
    });

    test(
      'should_fail_without_sending_when_local_progress_is_unreadable',
      () async {
        // Arrange
        local.loadAllFailure = broken;
        remote.remote = [withBest(lines, 300)];

        // Act
        final result = await sync.execute(const SyncProgress());

        // Assert
        expect(errorOf(result), broken);
        expect(remote.pushed, isEmpty);
      },
    );

    test('should_fail_without_sending_when_device_cannot_save', () async {
      // Arrange
      remote.remote = [withBest(lines, 300)];
      local.saveFailure = const AppError.storageUnavailable();

      // Act
      final result = await sync.execute(const SyncProgress());

      // Assert
      expect(errorOf(result), const AppError.storageUnavailable());
      expect(remote.pushed, isEmpty);
    });
  });
}
