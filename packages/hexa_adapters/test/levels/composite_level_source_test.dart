import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/level_fixtures.dart';
import '../support/stub_level_source.dart';

void main() {
  const fit = GameId('hexa-fit');
  const down = AppError('down', 'The source is down.');

  group('CompositeLevelSource', () {
    test('should_join_the_levels_when_sources_have_different_ones', () async {
      // Arrange
      final composite = CompositeLevelSource([
        StubLevelSource([levelDto('hexa-fit-01')]),
        StubLevelSource([levelDto('hexa-fit-02', order: 2)]),
      ]);

      // Act
      final levels = valueOf(await composite.levelsOf(fit));

      // Assert
      expect(levels.map((level) => level.id), ['hexa-fit-01', 'hexa-fit-02']);
    });

    test('should_override_asset_level_when_remote_has_same_id', () async {
      // Arrange
      final composite = CompositeLevelSource([
        StubLevelSource([levelDto('hexa-fit-01', order: 1)]),
        StubLevelSource([levelDto('hexa-fit-01', order: 7)]),
      ]);

      // Act
      final levels = valueOf(await composite.levelsOf(fit));

      // Assert
      expect(levels, hasLength(1));
      expect(levels.single.order, 7);
    });

    test('should_answer_no_levels_when_there_are_no_sources', () async {
      // Arrange
      final composite = CompositeLevelSource(const []);

      // Act
      final levels = valueOf(await composite.levelsOf(fit));

      // Assert
      expect(levels, isEmpty);
    });

    test(
      'should_keep_the_levels_that_answered_when_one_source_fails',
      () async {
        // Arrange
        final composite = CompositeLevelSource([
          StubLevelSource([levelDto('hexa-fit-01')]),
          StubLevelSource(const [], error: down),
        ]);

        // Act
        final levels = valueOf(await composite.levelsOf(fit));

        // Assert
        expect(levels.map((level) => level.id), ['hexa-fit-01']);
      },
    );

    test(
      'should_fail_with_the_first_failure_when_every_source_fails',
      () async {
        // Arrange
        const other = AppError('other', 'Another failure.');
        final composite = CompositeLevelSource([
          StubLevelSource(const [], error: down),
          StubLevelSource(const [], error: other),
        ]);

        // Act
        final result = await composite.levelsOf(fit);

        // Assert
        expect(errorOf(result), down);
      },
    );

    test(
      'should_fail_when_one_source_fails_and_the_others_have_no_levels',
      () async {
        // Arrange
        final composite = CompositeLevelSource([
          StubLevelSource(const []),
          StubLevelSource(const [], error: down),
        ]);

        // Act
        final result = await composite.levelsOf(fit);

        // Assert
        expect(errorOf(result), down);
      },
    );

    test('should_refresh_every_source_when_the_first_one_fails', () async {
      // Arrange
      final first = StubLevelSource(const [], error: down);
      final second = StubLevelSource(const []);
      final composite = CompositeLevelSource([first, second]);

      // Act
      final result = await composite.refresh(fit);

      // Assert
      expect(errorOf(result), down);
      expect(second.refreshes, 1);
    });

    test(
      'should_answer_the_first_failure_when_two_sources_fail_to_refresh',
      () async {
        // Arrange
        const other = AppError('other', 'Another failure.');
        final composite = CompositeLevelSource([
          StubLevelSource(const [], error: down),
          StubLevelSource(const [], error: other),
        ]);

        // Act
        final result = await composite.refresh(fit);

        // Assert
        expect(errorOf(result), down);
      },
    );

    test('should_succeed_when_every_source_refreshes', () async {
      // Arrange
      final composite = CompositeLevelSource([StubLevelSource(const [])]);

      // Act
      final result = await composite.refresh(fit);

      // Assert
      expect(result.isSuccess, isTrue);
    });
  });
}
