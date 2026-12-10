import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/variant_fixtures.dart';

void main() {
  final fixture = linesFixture();
  const serializer = LinesStateSerializer();

  JsonMap validJson() => serializer.toJson(fixture.stateAfter(42, 5));

  group('LinesStateSerializer', () {
    for (final seed in [1, 42, 2026]) {
      test('should_restore_equal_state_when_round_tripped_after_seeded_moves_'
          'with_seed_$seed', () {
        // Arrange
        final state = fixture.stateAfter(seed, 6);

        // Act
        final text = jsonEncode(serializer.toJson(state));
        final restored = valueOf(
          serializer.fromJson(jsonDecode(text) as JsonMap),
        );

        // Assert
        expect(occupiedCells(restored.board()), occupiedCells(state.board()));
        expect(restored.tray, state.tray);
        expect(restored.streak, state.streak);
        expect(jsonEncode(serializer.toJson(restored)), text);
      });
    }

    test('should_keep_the_streak_when_it_is_above_zero', () {
      // Arrange
      final json = validJson()..['streak'] = 3;

      // Act
      final restored = valueOf(serializer.fromJson(json));

      // Assert
      expect(restored.streak, 3);
    });

    test('should_fail_with_unreadable_data_when_json_is_empty', () {
      // Arrange
      final json = <String, dynamic>{};

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    for (final field in ['board', 'tray', 'streak']) {
      test('should_fail_with_unreadable_data_when_field_is_missing_$field', () {
        // Arrange
        final json = validJson()..remove(field);

        // Act
        final result = serializer.fromJson(json);

        // Assert
        expectUnreadable(result);
      });
    }

    test('should_fail_with_unreadable_data_when_streak_is_not_a_number', () {
      // Arrange
      final json = validJson()..['streak'] = 'three';

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test('should_fail_with_unreadable_data_when_a_tray_colour_is_unknown', () {
      // Arrange
      final json = validJson()
        ..['tray'] = [
          {
            'color': 'pink',
            'cells': [
              {'q': 0, 'r': 0},
            ],
          },
        ];

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test('should_fail_with_unreadable_data_when_a_tray_piece_has_no_cells', () {
      // Arrange
      final json = validJson()
        ..['tray'] = [
          {'color': 'red', 'cells': <dynamic>[]},
        ];

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test('should_fail_with_unreadable_data_when_a_board_colour_is_unknown', () {
      // Arrange
      final json = validJson()
        ..['board'] = [
          {'q': 0, 'r': 0, 'holds': 'pink'},
        ];

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test('should_fail_with_unreadable_data_when_the_board_has_no_cells', () {
      // Arrange
      final json = validJson()..['board'] = <dynamic>[];

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });
  });
}
