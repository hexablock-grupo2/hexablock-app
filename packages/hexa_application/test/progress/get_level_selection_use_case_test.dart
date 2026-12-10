import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_game_ports.dart';
import '../support/fake_server_ports.dart';
import '../support/result_reading.dart';

void main() {
  const fit = GameId('fit');
  const level1 = LevelId('level-1');
  const level2 = LevelId('level-2');
  const level3 = LevelId('level-3');
  const query = GetLevelSelection(fit);

  late StubLevelRepository levels;
  late InMemoryProgressRepository progress;
  late GetLevelSelectionUseCase selection;

  setUp(() {
    levels = StubLevelRepository();
    progress = InMemoryProgressRepository();
    selection = GetLevelSelectionUseCase(
      levels,
      progress,
      const LevelsProgressModel.withStars(),
    );
  });

  group('GetLevelSelectionUseCase', () {
    test(
      'should_list_levels_in_play_order_with_locks_when_selection_is_read',
      () async {
        // Arrange
        levels.levels[fit] = const [
          LevelRef(levelId: level3, order: 3),
          LevelRef(levelId: level1, order: 1),
          LevelRef(levelId: level2, order: 2),
        ];
        progress.saved[fit] = PlayerProgress.empty(fit).withLevel(
          level1,
          const LevelProgress(
            completed: true,
            best: Optional.of(Score(1400)),
            stars: 2,
          ),
        );

        // Act
        final result = await selection.execute(query);

        // Assert
        expect(valueOf(result), const [
          LevelSlot(
            levelId: level1,
            order: 1,
            unlocked: true,
            completed: true,
            stars: 2,
          ),
          LevelSlot(
            levelId: level2,
            order: 2,
            unlocked: true,
            completed: false,
            stars: 0,
          ),
          LevelSlot(
            levelId: level3,
            order: 3,
            unlocked: false,
            completed: false,
            stars: 0,
          ),
        ]);
      },
    );

    test(
      'should_unlock_only_the_first_level_when_nothing_was_played',
      () async {
        // Arrange
        levels.levels[fit] = const [
          LevelRef(levelId: level1, order: 1),
          LevelRef(levelId: level2, order: 2),
        ];

        // Act
        final result = await selection.execute(query);

        // Assert
        expect(valueOf(result).map((slot) => slot.unlocked), [true, false]);
      },
    );

    test('should_use_saved_levels_when_offline', () async {
      // Arrange
      levels.levels[fit] = const [LevelRef(levelId: level1, order: 1)];
      levels.refreshFailure = const AppError('network-unavailable', 'offline');

      // Act
      final result = await selection.execute(query);

      // Assert
      expect(valueOf(result).map((slot) => slot.levelId), [level1]);
      expect(levels.refreshCalls, 1);
    });

    test('should_include_new_levels_when_server_has_more', () async {
      // Arrange
      levels.levels[fit] = const [LevelRef(levelId: level1, order: 1)];
      levels.levelsFromServer[fit] = const [
        LevelRef(levelId: level2, order: 2),
      ];

      // Act
      final result = await selection.execute(query);

      // Assert
      expect(valueOf(result).map((slot) => slot.levelId), [level1, level2]);
    });

    test('should_answer_empty_list_when_game_has_no_levels', () async {
      // Arrange

      // Act
      final result = await selection.execute(query);

      // Assert
      expect(valueOf(result), isEmpty);
    });

    test('should_fail_when_saved_levels_cannot_be_read', () async {
      // Arrange
      levels.levelsFailure = const AppError('unreadable-data', 'broken');

      // Act
      final result = await selection.execute(query);

      // Assert
      expect(errorOf(result).code, 'unreadable-data');
    });

    test('should_fail_when_progress_is_unreadable', () async {
      // Arrange
      levels.levels[fit] = const [LevelRef(levelId: level1, order: 1)];
      progress.loadFailure = const AppError('unreadable-data', 'broken');

      // Act
      final result = await selection.execute(query);

      // Assert
      expect(errorOf(result).code, 'unreadable-data');
    });
  });
}
