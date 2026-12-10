import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/variant_fixtures.dart';

void main() {
  final fixture = mergeFixture();
  const serializer = MergeStateSerializer();

  JsonMap validJson() => serializer.toJson(fixture.stateAfter(42, 5));

  group('MergeStateSerializer', () {
    for (final seed in [1, 42, 2026]) {
      test('should_restore_equal_state_when_round_tripped_after_seeded_moves_'
          'with_seed_$seed', () {
        // Arrange
        final state = fixture.stateAfter(seed, 8);

        // Act
        final text = jsonEncode(serializer.toJson(state));
        final restored = valueOf(
          serializer.fromJson(jsonDecode(text) as JsonMap),
        );

        // Assert
        expect(occupiedCells(restored.board()), occupiedCells(state.board()));
        expect(jsonEncode(serializer.toJson(restored)), text);
      });
    }

    test(
      'should_restore_a_board_with_big_tiles_when_tiles_are_powers_of_two',
      () {
        // Arrange
        final board = HexBoard<NumberTile>.empty(HexagonShape(1))
            .put(const HexCoord(0, 0), NumberTile(2048))
            .put(const HexCoord(1, 0), NumberTile(4));

        // Act
        final restored = valueOf(
          serializer.fromJson(serializer.toJson(MergeState(board))),
        );

        // Assert
        expect(occupiedCells(restored.board()), {
          const HexCoord(0, 0): NumberTile(2048),
          const HexCoord(1, 0): NumberTile(4),
        });
      },
    );

    test('should_fail_with_unreadable_data_when_json_is_empty', () {
      // Arrange
      final json = <String, dynamic>{};

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test('should_fail_with_unreadable_data_when_the_board_is_missing', () {
      // Arrange
      final json = validJson()..remove('board');

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    for (final tile in [0, 1, 3, 6, -2, 'two']) {
      test('should_fail_with_unreadable_data_when_a_tile_is_$tile', () {
        // Arrange
        final json = validJson()
          ..['board'] = [
            {'q': 0, 'r': 0, 'holds': tile},
          ];

        // Act
        final result = serializer.fromJson(json);

        // Assert
        expectUnreadable(result);
      });
    }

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
