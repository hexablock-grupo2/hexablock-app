import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/level_fixtures.dart';
import '../support/stub_level_source.dart';

void main() {
  const fit = GameId('hexa-fit');

  group('LevelRepository', () {
    test('should_list_levels_in_play_order_when_source_is_unordered', () async {
      // Arrange
      final repository = LevelRepository(
        StubLevelSource([
          levelDto('hexa-fit-03', order: 3),
          levelDto('hexa-fit-01', order: 1),
          levelDto('hexa-fit-02', order: 2),
        ]),
      );

      // Act
      final levels = valueOf(await repository.levelsOf(fit));

      // Assert
      expect(levels, [
        const LevelRef(levelId: LevelId('hexa-fit-01'), order: 1),
        const LevelRef(levelId: LevelId('hexa-fit-02'), order: 2),
        const LevelRef(levelId: LevelId('hexa-fit-03'), order: 3),
      ]);
    });

    test('should_order_by_id_when_two_levels_share_an_order', () async {
      // Arrange
      final repository = LevelRepository(
        StubLevelSource([levelDto('b', order: 1), levelDto('a', order: 1)]),
      );

      // Act
      final levels = valueOf(await repository.levelsOf(fit));

      // Assert
      expect(levels.map((level) => level.levelId.value), ['a', 'b']);
    });

    test('should_answer_no_levels_when_the_game_has_none', () async {
      // Arrange
      final repository = LevelRepository(StubLevelSource(const []));

      // Act
      final levels = valueOf(await repository.levelsOf(fit));

      // Assert
      expect(levels, isEmpty);
    });

    test('should_fail_when_the_source_fails', () async {
      // Arrange
      const down = AppError('down', 'The source is down.');
      final repository = LevelRepository(
        StubLevelSource(const [], error: down),
      );

      // Act
      final result = await repository.levelsOf(fit);

      // Assert
      expect(errorOf(result), down);
    });

    test(
      'should_refresh_the_source_when_refresh_from_remote_is_asked',
      () async {
        // Arrange
        final source = StubLevelSource(const []);
        final repository = LevelRepository(source);

        // Act
        final result = await repository.refreshFromRemote(fit);

        // Assert
        expect(result.isSuccess, isTrue);
        expect(source.refreshes, 1);
      },
    );

    test('should_fail_when_the_source_cannot_refresh', () async {
      // Arrange
      const down = AppError('down', 'The source is down.');
      final repository = LevelRepository(
        StubLevelSource(const [], error: down),
      );

      // Act
      final result = await repository.refreshFromRemote(fit);

      // Assert
      expect(errorOf(result), down);
    });
  });
}
