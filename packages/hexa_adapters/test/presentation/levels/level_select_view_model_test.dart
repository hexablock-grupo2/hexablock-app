import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../../support/fake_game.dart';
import '../../support/fake_variant.dart';
import '../../support/result_reading.dart';
import '../../support/scripted_command.dart';

LevelSlot _slot(
  int order, {
  bool unlocked = true,
  bool completed = false,
  int stars = 0,
}) => LevelSlot(
  levelId: LevelId('lvl-$order'),
  order: order,
  unlocked: unlocked,
  completed: completed,
  stars: stars,
);

LevelSelectViewModel _viewModel(
  IQueryService<GetLevelSelection, List<LevelSlot>> levels,
  List<IPlayableVariant> variants,
) => LevelSelectViewModel(levels: levels, catalog: catalogOf(variants));

void main() {
  group('LevelSelectViewModel', () {
    test('should_map_every_slot_when_levels_load', () async {
      // Arrange
      final levels =
          ScriptedCommand<GetLevelSelection, List<LevelSlot>>.answering(
            Success([
              _slot(1, completed: true, stars: 3),
              _slot(2, unlocked: false),
            ]),
          );
      final viewModel = _viewModel(levels, [FakeVariant('g', hasLevels: true)]);

      // Act
      final result = await viewModel.slots(const GameId('g'));

      // Assert
      final slots = valueOf(result);
      expect(levels.requests.single.gameId, const GameId('g'));
      expect(slots.map((slot) => slot.levelId.value), ['lvl-1', 'lvl-2']);
      expect(slots.map((slot) => slot.unlocked), [true, false]);
      expect(slots.first.completed, isTrue);
      expect(slots.first.stars, 3);
    });

    test('should_summarise_progress_when_levels_load', () async {
      // Arrange
      final levels =
          ScriptedCommand<GetLevelSelection, List<LevelSlot>>.answering(
            Success([
              _slot(1, completed: true, stars: 3),
              _slot(2, completed: true, stars: 1),
              _slot(3),
            ]),
          );
      final viewModel = _viewModel(levels, [
        FakeVariant('g', hasLevels: true, maxStars: const Optional.of(3)),
      ]);

      // Act
      await viewModel.slots(const GameId('g'));

      // Assert
      expect(viewModel.state.completed, 2);
      expect(viewModel.state.stars, 4);
      expect(viewModel.state.maxStars, const Optional.of(3));
    });

    test('should_have_no_max_stars_when_variant_gives_none', () async {
      // Arrange
      final levels =
          ScriptedCommand<GetLevelSelection, List<LevelSlot>>.answering(
            Success([_slot(1)]),
          );
      final viewModel = _viewModel(levels, [FakeVariant('g', hasLevels: true)]);

      // Act
      await viewModel.slots(const GameId('g'));

      // Assert
      expect(viewModel.state.maxStars.isPresent, isFalse);
    });

    test('should_notify_listeners_when_levels_load', () async {
      // Arrange
      final levels =
          ScriptedCommand<GetLevelSelection, List<LevelSlot>>.answering(
            Success([_slot(1)]),
          );
      final viewModel = _viewModel(levels, [FakeVariant('g', hasLevels: true)]);
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      // Act
      await viewModel.slots(const GameId('g'));

      // Assert
      expect(notifications, 1);
    });

    test(
      'should_keep_previous_state_and_fail_when_levels_cannot_load',
      () async {
        // Arrange
        final levels = ScriptedCommand<GetLevelSelection, List<LevelSlot>>([
          Success<List<LevelSlot>, AppError>([_slot(1, completed: true)]),
          const Failure<List<LevelSlot>, AppError>(
            AdapterErrors.unreadableData,
          ),
        ]);
        final viewModel = _viewModel(levels, [
          FakeVariant('g', hasLevels: true),
        ]);
        await viewModel.slots(const GameId('g'));

        // Act
        final result = await viewModel.slots(const GameId('g'));

        // Assert
        expect(errorOf(result), AdapterErrors.unreadableData);
        expect(viewModel.state.slots, hasLength(1));
      },
    );

    test('should_keep_newest_levels_when_older_answer_arrives_last', () async {
      // Arrange
      final levels = OutOfOrderQuery<GetLevelSelection, List<LevelSlot>>();
      final viewModel = _viewModel(levels, [
        FakeVariant('a', hasLevels: true),
        FakeVariant('b', hasLevels: true),
      ]);
      final older = viewModel.slots(const GameId('a'));
      final newer = viewModel.slots(const GameId('b'));
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      // Act
      levels.answer(1, Success([_slot(1), _slot(2)]));
      await newer;
      levels.answer(0, Success([_slot(1)]));
      await older;

      // Assert
      expect(viewModel.state.slots, hasLength(2));
      expect(notifications, 1);
    });
  });
}
