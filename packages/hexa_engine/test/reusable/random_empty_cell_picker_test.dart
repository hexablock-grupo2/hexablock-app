import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/board_helpers.dart';
import '../support/fake_variant.dart';
import '../support/scripted_random_source.dart';

void main() {
  const picker = RandomEmptyCellPicker();

  group('RandomEmptyCellPicker', () {
    test('should_pick_the_cell_at_the_generated_index_when_board_is_empty', () {
      // Arrange
      final board = HexBoard<Pebble>.empty(HexagonShape(1));
      final random = ScriptedRandomSource([3]);

      // Act
      final picked = picker.pick(board, random);

      // Assert
      expect(picked, const Optional.of(HexCoord.origin));
      expect(random.requestedMaximums, [7]);
    });

    test('should_skip_occupied_cells_when_counting_empty_ones', () {
      // Arrange
      final board = boardWith(1, {HexCoord.origin: const Pebble(1)});
      final random = ScriptedRandomSource([3]);

      // Act
      final picked = picker.pick(board, random);

      // Assert
      expect(picked, const Optional.of(HexCoord(0, 1)));
      expect(random.requestedMaximums, [6]);
    });

    test('should_pick_the_only_empty_cell_when_all_others_are_taken', () {
      // Arrange
      final taken = {
        for (final at in HexagonShape(1).cells)
          if (at != const HexCoord(1, -1)) at: const Pebble(1),
      };
      final board = boardWith(1, taken);
      final random = ScriptedRandomSource([0]);

      // Act
      final picked = picker.pick(board, random);

      // Assert
      expect(picked, const Optional.of(HexCoord(1, -1)));
      expect(random.requestedMaximums, [1]);
    });

    test('should_answer_empty_when_board_is_full', () {
      // Arrange
      final full = {
        for (final at in HexagonShape(1).cells) at: const Pebble(1),
      };
      final board = boardWith(1, full);
      final random = ScriptedRandomSource(const []);

      // Act
      final picked = picker.pick(board, random);

      // Assert
      expect(picked, const Optional<HexCoord>.empty());
      expect(random.requestedMaximums, isEmpty);
    });

    test('should_pick_same_cell_when_seed_is_same', () {
      // Arrange
      PebbleFactory factoryWithSeed(int seed) {
        final factory = PebbleFactory(radius: 2);
        factory.createSession(seed, DateTime.utc(2026, 12, 10));
        return factory;
      }

      final board = HexBoard<Pebble>.empty(HexagonShape(2));
      final first = factoryWithSeed(42).lastRandom!;
      final second = factoryWithSeed(42).lastRandom!;

      // Act
      final firstPicks = [
        for (var i = 0; i < 5; i++) picker.pick(board, first),
      ];
      final secondPicks = [
        for (var i = 0; i < 5; i++) picker.pick(board, second),
      ];

      // Assert
      expect(secondPicks, firstPicks);
      expect(firstPicks.every((p) => p.isPresent), isTrue);
    });

    test('should_be_able_to_reach_every_empty_cell_when_numbers_vary', () {
      // Arrange
      final board = HexBoard<Pebble>.empty(HexagonShape(1));

      // Act
      final picked = {
        for (var index = 0; index < 7; index++)
          picker.pick(board, ScriptedRandomSource([index])),
      };

      // Assert
      expect(picked, hasLength(7));
    });

    test('should_never_pick_an_occupied_cell_when_some_cells_are_taken', () {
      // Arrange
      final taken = {
        const HexCoord(0, 0): const Pebble(1),
        const HexCoord(1, 0): const Pebble(1),
        const HexCoord(-1, 0): const Pebble(1),
      };
      final board = boardWith(1, taken);

      // Act
      final picked = [
        for (var index = 0; index < 4; index++)
          picker.pick(board, ScriptedRandomSource([index])),
      ];

      // Assert
      expect(picked.every((p) => p.isPresent), isTrue);
      expect(
        picked.map(
          (p) => switch (p) {
            Present(:final value) => taken.containsKey(value),
            Empty() => true,
          },
        ),
        everyElement(isFalse),
      );
    });

    test('should_not_change_the_board_when_a_cell_is_picked', () {
      // Arrange
      final taken = {HexCoord.origin: const Pebble(1)};
      final board = boardWith(1, taken);

      // Act
      final picked = picker.pick(board, ScriptedRandomSource([0]));

      // Assert
      expect(picked.isPresent, isTrue);
      expect(contentsOf(board), taken);
    });
  });
}
