import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/variant_fixtures.dart';

void main() {
  final fixture = sortFixture();
  const serializer = SortStateSerializer();

  JsonMap validJson() => serializer.toJson(fixture.stateAfter(42, 5));

  group('SortStateSerializer', () {
    for (final seed in [1, 42, 2026]) {
      test('should_restore_equal_state_when_round_tripped_after_seeded_moves_'
          'with_seed_$seed', () {
        // Arrange
        final state = fixture.stateAfter(seed, 7);

        // Act
        final text = jsonEncode(serializer.toJson(state));
        final restored = valueOf(
          serializer.fromJson(jsonDecode(text) as JsonMap),
        );

        // Assert
        expect(occupiedCells(restored.board()), occupiedCells(state.board()));
        expect(restored.next, state.next);
        expect(restored.goalsDone, state.goalsDone);
        expect(restored.goalsTarget, state.goalsTarget);
        expect(jsonEncode(serializer.toJson(restored)), text);
      });
    }

    test('should_keep_the_order_of_the_chips_when_a_stack_has_two_colours', () {
      // Arrange
      final stack = ColorStack(const [
        TileColor.red,
        TileColor.red,
        TileColor.blue,
      ]);
      final state = SortState(
        HexBoard<ColorStack>.empty(HexagonShape(1))
            .put(const HexCoord(0, 0), stack),
        next: ColorStack.of(TileColor.green, 2),
        goalsDone: 1,
        goalsTarget: 4,
      );

      // Act
      final restored = valueOf(serializer.fromJson(serializer.toJson(state)));

      // Assert
      expect(restored.board().cellAt(const HexCoord(0, 0)), Optional.of(stack));
      expect(restored.goalsDone, 1);
      expect(restored.goalsTarget, 4);
    });

    test('should_fail_with_unreadable_data_when_json_is_empty', () {
      // Arrange
      final json = <String, dynamic>{};

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    for (final field in ['board', 'next', 'goalsDone', 'goalsTarget']) {
      test('should_fail_with_unreadable_data_when_field_is_missing_$field', () {
        // Arrange
        final json = validJson()..remove(field);

        // Act
        final result = serializer.fromJson(json);

        // Assert
        expectUnreadable(result);
      });
    }

    test('should_fail_with_unreadable_data_when_next_stack_is_empty', () {
      // Arrange
      final json = validJson()..['next'] = <dynamic>[];

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test(
      'should_fail_with_unreadable_data_when_next_stack_has_unknown_colour',
      () {
        // Arrange
        final json = validJson()..['next'] = ['red', 'pink'];

        // Act
        final result = serializer.fromJson(json);

        // Assert
        expectUnreadable(result);
      },
    );

    test('should_fail_with_unreadable_data_when_goals_are_not_numbers', () {
      // Arrange
      final json = validJson()..['goalsDone'] = 'one';

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test('should_fail_with_unreadable_data_when_a_board_stack_is_empty', () {
      // Arrange
      final json = validJson()
        ..['board'] = [
          {'q': 0, 'r': 0, 'holds': <dynamic>[]},
        ];

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });
  });
}
