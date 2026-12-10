import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';
import '../support/variant_fixtures.dart';

void main() {
  final fixture = fitFixture();
  const serializer = FitStateSerializer();

  JsonMap validJson() => serializer.toJson(fixture.stateAfter(42, 5));

  group('FitStateSerializer', () {
    for (final seed in [1, 42, 2026]) {
      test('should_restore_equal_state_when_round_tripped_after_seeded_moves_'
          'with_seed_$seed', () {
        // Arrange
        final state = fixture.stateAfter(seed, 5);

        // Act
        final text = jsonEncode(serializer.toJson(state));
        final restored = valueOf(
          serializer.fromJson(jsonDecode(text) as JsonMap),
        );

        // Assert
        expect(occupiedCells(restored.board()), occupiedCells(state.board()));
        expect(restored.pieces, state.pieces);
        expect(jsonEncode(serializer.toJson(restored)), text);
      });
    }

    test('should_keep_the_turn_of_each_piece_when_pieces_were_rotated', () {
      // Arrange
      final session = fixture.newGame(1, DateTime.utc(2026, 12, 10));
      expect(
        session
            .play(
              const RotateFitPiece(PieceId(1), RotationDirection.clockwise),
              DateTime.utc(2026, 12, 10),
            )
            .isSuccess,
        isTrue,
      );
      final state = session.current().state;

      // Act
      final restored = valueOf(serializer.fromJson(serializer.toJson(state)));

      // Assert
      expect(restored.pieces, state.pieces);
      expect(
        restored.pieces.first,
        isNot(fixture.stateAfter(1, 0).pieces.first),
      );
    });

    test(
      'should_restore_which_pieces_are_placed_when_figure_is_half_covered',
      () {
        // Arrange
        final state = fixture.stateAfter(42, 3);

        // Act
        final restored = valueOf(serializer.fromJson(serializer.toJson(state)));

        // Assert
        for (final piece in state.pieces) {
          expect(restored.isPlaced(piece.id), state.isPlaced(piece.id));
        }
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

    for (final field in ['board', 'pieces']) {
      test('should_fail_with_unreadable_data_when_field_is_missing_$field', () {
        // Arrange
        final json = validJson()..remove(field);

        // Act
        final result = serializer.fromJson(json);

        // Assert
        expectUnreadable(result);
      });
    }

    test(
      'should_fail_with_unreadable_data_when_a_piece_id_is_not_a_number',
      () {
        // Arrange
        final json = validJson()
          ..['pieces'] = [
            {
              'id': 'one',
              'cells': [
                {'q': 0, 'r': 0},
              ],
            },
          ];

        // Act
        final result = serializer.fromJson(json);

        // Assert
        expectUnreadable(result);
      },
    );

    test('should_fail_with_unreadable_data_when_a_piece_has_no_cells', () {
      // Arrange
      final json = validJson()
        ..['pieces'] = [
          {'id': 1, 'cells': <dynamic>[]},
        ];

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test('should_fail_with_unreadable_data_when_a_board_cell_holds_text', () {
      // Arrange
      final json = validJson()
        ..['board'] = [
          {'q': 0, 'r': 0, 'holds': 'piece-1'},
        ];

      // Act
      final result = serializer.fromJson(json);

      // Assert
      expectUnreadable(result);
    });
  });
}
