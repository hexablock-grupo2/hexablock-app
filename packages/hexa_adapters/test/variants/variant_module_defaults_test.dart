import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/level_fixtures.dart';
import '../support/stub_level_source.dart';

PlayerProgress _endless(GameId game) =>
    PlayerProgress.empty(game).withBestScore(const Score(120));

PlayerProgress _levelWon(GameId game, String level) =>
    PlayerProgress.empty(game).withLevel(
      LevelId(level),
      const LevelProgress(
        completed: true,
        best: Optional.of(Score(1500)),
        stars: 2,
      ),
    );

void main() {
  final sources = StubLevelSource([
    levelDto('hexa-fit-01'),
    levelDto('hexa-sort-01', gameId: 'hexa-sort', section: sortSection()),
  ]);

  group('modules registered without arguments', () {
    test('should_send_stars_without_score_when_fit_module_is_default', () {
      // Arrange
      const module = HexaFitModule();
      final progress = _levelWon(const GameId('hexa-fit'), 'hexa-fit-01');

      // Act
      final results = module.submission().resultsOf(progress);

      // Assert
      expect(results.single.stars, const Optional.of(2));
      expect(results.single.score, const Optional<int>.empty());
    });

    test('should_send_score_without_stars_when_sort_module_is_default', () {
      // Arrange
      const module = HexaSortModule();
      final progress = _levelWon(const GameId('hexa-sort'), 'hexa-sort-01');

      // Act
      final results = module.submission().resultsOf(progress);

      // Assert
      expect(results.single.score, const Optional.of(1500));
      expect(results.single.stars, const Optional<int>.empty());
    });

    test('should_send_a_defeat_with_score_when_lines_module_is_default', () {
      // Arrange
      const module = HexaLinesModule();

      // Act
      final results = module.submission().resultsOf(
        _endless(const GameId('hexa-lines')),
      );

      // Assert
      expect(results.single.outcome, GameOutcome.defeat);
      expect(results.single.levelId, const Optional<String>.empty());
      expect(results.single.score, const Optional.of(120));
    });

    test('should_send_a_defeat_with_score_when_merge_module_is_default', () {
      // Arrange
      const module = HexaMergeModule();

      // Act
      final results = module.submission().resultsOf(
        _endless(const GameId('hexa-merge')),
      );

      // Assert
      expect(results.single.outcome, GameOutcome.defeat);
      expect(results.single.score, const Optional.of(120));
    });

    test('should_build_the_level_factory_when_fit_module_is_default', () async {
      // Arrange
      const module = HexaFitModule();
      final provider = module.factories(sources);

      // Act
      final factory = valueOf(
        await provider.factoryFor(const Optional.of(LevelId('hexa-fit-01'))),
      );

      // Assert
      expect(factory.gameId(), const GameId('hexa-fit'));
      expect(factory.levelId(), const Optional.of(LevelId('hexa-fit-01')));
    });

    test(
      'should_build_the_level_factory_when_sort_module_is_default',
      () async {
        // Arrange
        const module = HexaSortModule();
        final provider = module.factories(sources);

        // Act
        final factory = valueOf(
          await provider.factoryFor(const Optional.of(LevelId('hexa-sort-01'))),
        );

        // Assert
        expect(factory.gameId(), const GameId('hexa-sort'));
        expect(factory.levelId(), const Optional.of(LevelId('hexa-sort-01')));
      },
    );

    test(
      'should_build_the_endless_factory_when_lines_module_is_default',
      () async {
        // Arrange
        const module = HexaLinesModule();
        final provider = module.factories(sources);

        // Act
        final factory = valueOf(
          await provider.factoryFor(const Optional.empty()),
        );

        // Assert
        expect(factory.gameId(), const GameId('hexa-lines'));
      },
    );

    test(
      'should_build_the_endless_factory_when_merge_module_is_default',
      () async {
        // Arrange
        const module = HexaMergeModule();
        final provider = module.factories(sources);

        // Act
        final factory = valueOf(
          await provider.factoryFor(const Optional.empty()),
        );

        // Assert
        expect(factory.gameId(), const GameId('hexa-merge'));
      },
    );

    test(
      'should_fail_level_not_found_when_an_endless_default_gets_a_level',
      () async {
        // Arrange
        const module = HexaLinesModule();
        final provider = module.factories(sources);

        // Act
        final result = await provider.factoryFor(
          const Optional.of(LevelId('hexa-lines-01')),
        );

        // Assert
        expect(errorOf(result), AdapterErrors.levelNotFound);
      },
    );

    test(
      'should_use_the_levels_it_is_given_when_factories_are_asked',
      () async {
        // Arrange
        const module = HexaFitModule();
        final provider = module.factories(StubLevelSource(const []));

        // Act
        final result = await provider.factoryFor(
          const Optional.of(LevelId('hexa-fit-01')),
        );

        // Assert
        expect(errorOf(result), AdapterErrors.levelNotFound);
      },
    );

    test(
      'should_use_the_given_factories_when_overriding_the_default',
      () async {
        // Arrange
        final custom = HexaLinesFactory(radius: 5);
        final module = HexaLinesModule(
          factories: (_) => EndlessGameFactoryProvider(custom),
        );

        // Act
        final factory = valueOf(
          await module.factories(sources).factoryFor(const Optional.empty()),
        );

        // Assert
        expect(identical(factory, custom), isTrue);
      },
    );

    test('should_use_the_given_submission_when_overriding_the_default', () {
      // Arrange
      const custom = LevelScoreSubmission();
      const module = HexaFitModule(submission: custom);

      // Act
      final submission = module.submission();

      // Assert
      expect(identical(submission, custom), isTrue);
    });
  });
}
