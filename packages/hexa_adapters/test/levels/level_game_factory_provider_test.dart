import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/level_fixtures.dart';
import '../support/stub_level_source.dart';

void main() {
  const fit = GameId('hexa-fit');
  const level1 = LevelId('hexa-fit-01');

  LevelGameFactoryProvider<PieceId, FitMove, FitState, FitPiece, FitLevel>
  fitProvider(ILevelSource source) => LevelGameFactoryProvider(
    gameId: fit,
    source: source,
    reader: const FitLevelReader(),
    build: HexaFitFactory.new,
  );

  group('LevelGameFactoryProvider', () {
    test('should_build_the_factory_of_the_level_when_it_exists', () async {
      // Arrange
      final provider = fitProvider(StubLevelSource([levelDto('hexa-fit-01')]));

      // Act
      final factory = valueOf(
        await provider.factoryFor(const Optional.of(level1)),
      );

      // Assert
      expect(factory.gameId(), fit);
      expect(factory.levelId(), const Optional.of(level1));
    });

    test('should_pick_the_level_asked_when_the_source_has_several', () async {
      // Arrange
      final provider = fitProvider(
        StubLevelSource([
          levelDto('hexa-fit-01'),
          levelDto('hexa-fit-02', order: 2),
        ]),
      );

      // Act
      final factory = valueOf(
        await provider.factoryFor(const Optional.of(LevelId('hexa-fit-02'))),
      );

      // Assert
      expect(factory.levelId(), const Optional.of(LevelId('hexa-fit-02')));
    });

    test('should_fail_level_required_when_no_level_is_given', () async {
      // Arrange
      final provider = fitProvider(StubLevelSource([levelDto('hexa-fit-01')]));

      // Act
      final result = await provider.factoryFor(const Optional.empty());

      // Assert
      expect(errorOf(result), AdapterErrors.levelRequired);
    });

    test('should_fail_level_not_found_when_id_unknown', () async {
      // Arrange
      final provider = fitProvider(StubLevelSource([levelDto('hexa-fit-01')]));

      // Act
      final result = await provider.factoryFor(
        const Optional.of(LevelId('hexa-fit-99')),
      );

      // Assert
      expect(errorOf(result), AdapterErrors.levelNotFound);
    });

    test(
      'should_fail_invalid_level_when_the_level_data_is_not_valid',
      () async {
        // Arrange
        final section = fitSection()..remove('thresholds');
        final provider = fitProvider(
          StubLevelSource([levelDto('hexa-fit-01', section: section)]),
        );

        // Act
        final result = await provider.factoryFor(const Optional.of(level1));

        // Assert
        final error = errorOf(result);
        expect(error.code, 'invalid-level');
        expect(error.message, contains('star limits'));
      },
    );

    test('should_fail_when_the_source_fails', () async {
      // Arrange
      const down = AppError('down', 'The source is down.');
      final provider = fitProvider(StubLevelSource(const [], error: down));

      // Act
      final result = await provider.factoryFor(const Optional.of(level1));

      // Assert
      expect(errorOf(result), down);
    });

    test(
      'should_serve_another_game_when_given_its_reader_and_factory',
      () async {
        // Arrange
        const sort = GameId('hexa-sort');
        final provider =
            LevelGameFactoryProvider<
              ColorStack,
              PlaceStack,
              SortState,
              ColorStack,
              SortLevel
            >(
              gameId: sort,
              source: StubLevelSource([
                levelDto(
                  'hexa-sort-01',
                  gameId: 'hexa-sort',
                  section: sortSection(),
                ),
              ]),
              reader: const SortLevelReader(),
              build: HexaSortFactory.new,
            );

        // Act
        final factory = valueOf(
          await provider.factoryFor(const Optional.of(LevelId('hexa-sort-01'))),
        );

        // Assert
        expect(factory.gameId(), sort);
      },
    );
  });
}
