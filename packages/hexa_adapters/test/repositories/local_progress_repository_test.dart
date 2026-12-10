import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/in_memory_key_value_store.dart';

void main() {
  const lines = GameId('hexa-lines');
  const fit = GameId('hexa-fit');
  const level1 = LevelId('fit-01');

  late InMemoryKeyValueStore store;
  late LocalProgressRepository repository;

  setUp(() {
    store = InMemoryKeyValueStore();
    repository = LocalProgressRepository(store);
  });

  PlayerProgress fitProgress() => PlayerProgress.empty(fit).withLevel(
    level1,
    const LevelProgress(
      completed: true,
      best: Optional.of(Score(1700)),
      stars: 3,
    ),
  );

  group('LocalProgressRepository', () {
    test('should_answer_empty_progress_when_nothing_is_saved', () async {
      // Arrange

      // Act
      final result = await repository.load(lines);

      // Assert
      final progress = valueOf(result);
      expect(progress.gameId, lines);
      expect(progress.bestScore.isPresent, isFalse);
      expect(progress.levels(), isEmpty);
    });

    test('should_load_the_best_score_when_it_was_saved', () async {
      // Arrange
      final saved = PlayerProgress.empty(lines).withBestScore(const Score(420));
      expect((await repository.save(saved)).isSuccess, isTrue);

      // Act
      final result = await LocalProgressRepository(store).load(lines);

      // Assert
      expect(valueOf(result).bestScore, const Optional.of(Score(420)));
    });

    test('should_load_levels_with_stars_when_they_were_saved', () async {
      // Arrange
      expect((await repository.save(fitProgress())).isSuccess, isTrue);

      // Act
      final result = await LocalProgressRepository(store).load(fit);

      // Assert
      expect(valueOf(result).levels(), fitProgress().levels());
    });

    test('should_keep_each_game_apart_when_several_are_saved', () async {
      // Arrange
      expect(
        (await repository.save(
          PlayerProgress.empty(lines).withBestScore(const Score(10)),
        )).isSuccess,
        isTrue,
      );
      expect((await repository.save(fitProgress())).isSuccess, isTrue);

      // Act
      final linesProgress = valueOf(await repository.load(lines));
      final fitLoaded = valueOf(await repository.load(fit));

      // Assert
      expect(linesProgress.levels(), isEmpty);
      expect(fitLoaded.bestScore.isPresent, isFalse);
      expect(fitLoaded.levels(), hasLength(1));
    });

    test('should_replace_the_progress_when_the_game_is_saved_again', () async {
      // Arrange
      expect(
        (await repository.save(
          PlayerProgress.empty(lines).withBestScore(const Score(10)),
        )).isSuccess,
        isTrue,
      );
      expect(
        (await repository.save(
          PlayerProgress.empty(lines).withBestScore(const Score(99)),
        )).isSuccess,
        isTrue,
      );

      // Act
      final result = await repository.load(lines);

      // Assert
      expect(valueOf(result).bestScore, const Optional.of(Score(99)));
    });

    test('should_fail_instead_of_answering_empty_when_saved_progress_is_unreadable', () async {
      // Arrange
      expect((await repository.save(fitProgress())).isSuccess, isTrue);
      store.corruptAll('{broken');

      // Act
      final result = await repository.load(fit);

      // Assert
      expectUnreadable(result);
    });

    test(
      'should_fail_with_unreadable_data_when_saved_progress_has_another_shape',
      () async {
        // Arrange
        expect((await repository.save(fitProgress())).isSuccess, isTrue);
        store.corruptAll('{"hello": "world"}');

        // Act
        final result = await repository.load(fit);

        // Assert
        expectUnreadable(result);
      },
    );

    test('should_fail_with_unreadable_data_when_device_cannot_read', () async {
      // Arrange
      store.failReads = true;

      // Act
      final result = await repository.load(fit);

      // Assert
      expectUnreadable(result);
    });

    test(
      'should_not_overwrite_unreadable_progress_when_it_is_only_loaded',
      () async {
        // Arrange
        expect((await repository.save(fitProgress())).isSuccess, isTrue);
        store.corruptAll('{broken');

        // Act
        final loaded = await repository.load(fit);

        // Assert
        expect(loaded.isSuccess, isFalse);
        expect(store.texts.values.single, '{broken');
      },
    );

    test('should_keep_previous_progress_when_write_fails', () async {
      // Arrange
      expect(
        (await repository.save(
          PlayerProgress.empty(lines).withBestScore(const Score(10)),
        )).isSuccess,
        isTrue,
      );
      store.failWrites = true;

      // Act
      final saved = await repository.save(
        PlayerProgress.empty(lines).withBestScore(const Score(500)),
      );
      store.failWrites = false;
      final loaded = await repository.load(lines);

      // Assert
      expect(errorOf(saved), const AppError.storageUnavailable());
      expect(valueOf(loaded).bestScore, const Optional.of(Score(10)));
    });

    test('should_load_every_played_game_when_all_are_loaded', () async {
      // Arrange
      expect(
        (await repository.save(
          PlayerProgress.empty(lines).withBestScore(const Score(10)),
        )).isSuccess,
        isTrue,
      );
      expect((await repository.save(fitProgress())).isSuccess, isTrue);

      // Act
      final result = await repository.loadAll();

      // Assert
      expect(valueOf(result).map((progress) => progress.gameId), [lines, fit]);
    });

    test(
      'should_ignore_other_saved_data_when_all_progress_is_loaded',
      () async {
        // Arrange
        expect((await repository.save(fitProgress())).isSuccess, isTrue);
        expect(
          (await LocalSettingsRepository(store)
                  .save(const UserSettings.defaults()))
              .isSuccess,
          isTrue,
        );

        // Act
        final result = await repository.loadAll();

        // Assert
        expect(valueOf(result).map((progress) => progress.gameId), [fit]);
      },
    );

    test('should_answer_an_empty_list_when_no_game_was_played', () async {
      // Arrange

      // Act
      final result = await repository.loadAll();

      // Assert
      expect(valueOf(result), isEmpty);
    });

    test(
      'should_fail_with_unreadable_data_when_one_game_is_unreadable',
      () async {
        // Arrange
        expect((await repository.save(fitProgress())).isSuccess, isTrue);
        expect(
          (await repository.save(
            PlayerProgress.empty(lines).withBestScore(const Score(10)),
          )).isSuccess,
          isTrue,
        );
        store.texts['progress.hexa-lines'] = 'not json';

        // Act
        final result = await repository.loadAll();

        // Assert
        expectUnreadable(result);
      },
    );

    test('should_fail_when_the_device_cannot_list_the_saved_games', () async {
      // Arrange
      store.failReads = true;

      // Act
      final result = await repository.loadAll();

      // Assert
      expectUnreadable(result);
    });
  });
}
