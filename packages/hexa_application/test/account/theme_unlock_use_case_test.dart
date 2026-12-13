import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_game_ports.dart';
import '../support/result_reading.dart';

final class _InMemoryThemeUnlockRepository implements IThemeUnlockRepository {
  Set<String> unlocked = {};
  AppError? loadFailure;
  AppError? saveFailure;
  int saveCalls = 0;

  @override
  Future<Result<Set<String>, AppError>> loadUnlocked() async {
    if (loadFailure case final error?) {
      return Failure(error);
    }
    return Success(Set.unmodifiable(unlocked));
  }

  @override
  Future<Result<void, AppError>> saveUnlocked(Set<String> themeIds) async {
    saveCalls++;
    if (saveFailure case final error?) {
      return Failure(error);
    }
    unlocked = Set.of(themeIds);
    return const Success(null);
  }
}

void main() {
  const fitId = GameId('game-a');
  const linesId = GameId('game-b');
  const rules = [
    ThemeUnlockRule(
      themeId: 'paper',
      gameId: fitId,
      requirement: ThemeUnlockRequirement.levelsCompleted(8),
    ),
    ThemeUnlockRule(
      themeId: 'neon',
      gameId: linesId,
      requirement: ThemeUnlockRequirement.bestScore(500),
    ),
  ];

  late InMemoryProgressRepository progress;
  late _InMemoryThemeUnlockRepository unlocks;

  setUp(() {
    progress = InMemoryProgressRepository();
    unlocks = _InMemoryThemeUnlockRepository();
  });

  GetAvailableThemesUseCase makeUseCase() => GetAvailableThemesUseCase(
    progress: progress,
    unlocks: unlocks,
    themes: const ['default', 'light', 'paper', 'neon'],
    rules: rules,
  );

  group('GetAvailableThemesUseCase', () {
    test('should_unlock_themes_without_rules_when_progress_is_empty', () async {
      // Arrange
      final useCase = makeUseCase();

      // Act
      final available = valueOf(
        await useCase.execute(const GetAvailableThemes()),
      );

      // Assert
      expect(available.map((t) => (t.themeId, t.unlocked)).toList(), [
        ('default', true),
        ('light', true),
        ('paper', false),
        ('neon', false),
      ]);
      expect(available[2].currentProgress, 0);
      expect(available[2].targetProgress, 8);
      expect(available[3].currentProgress, 0);
      expect(available[3].targetProgress, 500);
      expect(unlocks.saveCalls, 0);
    });

    test(
      'should_unlock_and_persist_theme_when_level_milestone_is_reached',
      () async {
        // Arrange
        var fitProgress = PlayerProgress.empty(fitId);
        for (var i = 1; i <= 8; i++) {
          fitProgress = fitProgress.withLevel(
            LevelId('lvl-$i'),
            const LevelProgress(
              completed: true,
              best: Optional.of(Score(100)),
              stars: 2,
            ),
          );
        }
        await progress.save(fitProgress);
        final useCase = makeUseCase();

        // Act
        final available = valueOf(
          await useCase.execute(const GetAvailableThemes()),
        );

        // Assert
        expect(available[2].unlocked, isTrue);
        expect(available[2].currentProgress, 8);
        expect(available[3].unlocked, isFalse);
        expect(unlocks.unlocked, {'paper'});
        expect(unlocks.saveCalls, 1);
      },
    );

    test(
      'should_unlock_and_persist_theme_when_score_milestone_is_reached',
      () async {
        // Arrange
        await progress.save(
          PlayerProgress.empty(linesId).withBestScore(const Score(500)),
        );
        final useCase = makeUseCase();

        // Act
        final available = valueOf(
          await useCase.execute(const GetAvailableThemes()),
        );

        // Assert
        expect(available[3].unlocked, isTrue);
        expect(available[3].currentProgress, 500);
        expect(unlocks.unlocked, {'neon'});
      },
    );

    test(
      'should_keep_theme_unlocked_when_persisted_even_after_progress_reset',
      () async {
        // Arrange
        unlocks.unlocked = {'paper'};
        final useCase = makeUseCase();

        // Act
        final available = valueOf(
          await useCase.execute(const GetAvailableThemes()),
        );

        // Assert
        expect(available[2].unlocked, isTrue);
        expect(available[2].currentProgress, 0);
        expect(unlocks.saveCalls, 0);
      },
    );

    test('should_fail_when_unlock_storage_cannot_be_read', () async {
      // Arrange
      unlocks.loadFailure = const AppError.storageUnavailable();
      final useCase = makeUseCase();

      // Act
      final result = await useCase.execute(const GetAvailableThemes());

      // Assert
      expect(errorOf(result), const AppError.storageUnavailable());
    });

    test('should_fail_when_persisting_new_unlocks_fails', () async {
      // Arrange
      await progress.save(
        PlayerProgress.empty(linesId).withBestScore(const Score(600)),
      );
      unlocks.saveFailure = const AppError.storageUnavailable();
      final useCase = makeUseCase();

      // Act
      final result = await useCase.execute(const GetAvailableThemes());

      // Assert
      expect(errorOf(result), const AppError.storageUnavailable());
    });
  });

  group('CheckThemeUnlocksUseCase', () {
    CheckThemeUnlocksUseCase makeCheckUseCase() => CheckThemeUnlocksUseCase(
      progress: progress,
      unlocks: unlocks,
      themes: const ['default', 'light', 'paper', 'neon'],
      rules: rules,
    );

    test(
      'should_unlock_and_return_new_theme_once_when_live_score_reaches_goal',
      () async {
        // Arrange
        final useCase = makeCheckUseCase();

        // Act
        final first = valueOf(
          await useCase.execute(
            const CheckThemeUnlocks(
              gameId: Optional.of(linesId),
              score: Optional.of(520),
            ),
          ),
        );
        final second = valueOf(
          await useCase.execute(
            const CheckThemeUnlocks(
              gameId: Optional.of(linesId),
              score: Optional.of(640),
            ),
          ),
        );

        // Assert
        expect(first, ['neon']);
        expect(second, isEmpty);
        expect(unlocks.unlocked, contains('neon'));
      },
    );

    test(
      'should_unlock_level_theme_when_completed_levels_reach_milestone',
      () async {
        // Arrange
        var fitProgress = PlayerProgress.empty(fitId);
        for (var i = 1; i <= 8; i++) {
          fitProgress = fitProgress.withLevel(
            LevelId('fit-$i'),
            const LevelProgress(
              completed: true,
              best: Optional.of(Score(100)),
              stars: 2,
            ),
          );
        }
        await progress.save(fitProgress);
        final useCase = makeCheckUseCase();

        // Act
        final unlocked = valueOf(
          await useCase.execute(
            const CheckThemeUnlocks(gameId: Optional.of(fitId)),
          ),
        );

        // Assert
        expect(unlocked, ['paper']);
        expect(unlocks.unlocked, contains('paper'));
      },
    );
  });
}
