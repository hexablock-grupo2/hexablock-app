import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_variant.dart';
import '../support/result_helpers.dart';

void main() {
  PebbleRules rulesWith({
    int radius = 1,
    void Function(String, PebbleState)? onStep,
    ({HexCoord at, Pebble pebble})? resolveAdds,
  }) => PebbleRules(
    HexagonShape(radius),
    FixedPieceSource(const [Pebble(1)]),
    onStep: onStep,
    resolveAdds: resolveAdds,
  );

  const dropAtOrigin = DropPebble(HexCoord.origin);

  group('GameRulesTemplate', () {
    test(
      'should_run_validate_apply_resolve_evaluate_in_order_when_move_is_valid',
      () {
        // Arrange
        final steps = <String>[];
        final rules = rulesWith(onStep: (step, _) => steps.add(step));

        // Act
        final result = rules.playTurn(
          rules.initialState(),
          dropAtOrigin,
          Duration.zero,
        );

        // Assert
        expect(result.isSuccess, isTrue);
        expect(steps, ['validate', 'apply', 'resolve', 'evaluate']);
      },
    );

    test('should_not_apply_when_validation_fails', () {
      // Arrange
      final steps = <String>[];
      final rules = rulesWith(onStep: (step, _) => steps.add(step));

      // Act
      final result = rules.playTurn(
        rules.initialState(),
        const DropPebble(HexCoord(5, 5)),
        Duration.zero,
      );

      // Assert
      expect(failureOf(result), PebbleRules.offBoard);
      expect(steps, ['validate']);
    });

    test('should_answer_the_reason_of_validation_when_cell_is_taken', () {
      // Arrange
      final rules = rulesWith();
      final state = successOf(
        rules.playTurn(rules.initialState(), dropAtOrigin, Duration.zero),
      ).state;

      // Act
      final second = rules.playTurn(state, dropAtOrigin, Duration.zero);

      // Assert
      expect(failureOf(second), PebbleRules.cellTaken);
    });

    test('should_pass_the_applied_state_to_resolve_when_move_is_valid', () {
      // Arrange
      final seen = <String, int>{};
      final rules = rulesWith(
        onStep: (step, state) =>
            seen[step] = occupiedCells(state.board()).length,
      );

      // Act
      final result = rules.playTurn(
        rules.initialState(),
        dropAtOrigin,
        Duration.zero,
      );

      // Assert
      expect(result.isSuccess, isTrue);
      expect(seen['validate'], 0);
      expect(seen['apply'], 0);
      expect(seen['resolve'], 1);
      expect(seen['evaluate'], 1);
    });

    test('should_evaluate_the_state_after_resolve_when_resolve_changes_it', () {
      // Arrange
      final seen = <String, int>{};
      final rules = rulesWith(
        onStep: (step, state) =>
            seen[step] = occupiedCells(state.board()).length,
        resolveAdds: (at: const HexCoord(1, 0), pebble: const Pebble(7)),
      );

      // Act
      final turn = successOf(
        rules.playTurn(rules.initialState(), dropAtOrigin, Duration.zero),
      );

      // Assert
      expect(seen['resolve'], 1);
      expect(seen['evaluate'], 2);
      expect(occupiedCells(turn.state.board()), hasLength(2));
    });

    test('should_list_apply_events_before_resolve_events_when_both_happen', () {
      // Arrange
      final rules = rulesWith(
        resolveAdds: (at: const HexCoord(1, 0), pebble: const Pebble(7)),
      );

      // Act
      final turn = successOf(
        rules.playTurn(rules.initialState(), dropAtOrigin, Duration.zero),
      );

      // Assert
      expect(turn.events.map((e) => e.name()), [
        'pebble-placed',
        'pebble-settled',
      ]);
    });

    test('should_change_nothing_in_resolve_when_it_is_not_overridden', () {
      // Arrange
      final rules = rulesWith();

      // Act
      final turn = successOf(
        rules.playTurn(rules.initialState(), dropAtOrigin, Duration.zero),
      );

      // Assert
      expect(turn.events.map((e) => e.name()), ['pebble-placed']);
      expect(turn.outcome, GameOutcome.inProgress);
    });

    test(
      'should_answer_the_verdict_of_evaluate_when_the_turn_ends_the_game',
      () {
        // Arrange
        final rules = rulesWith(radius: 0);

        // Act
        final turn = successOf(
          rules.playTurn(rules.initialState(), dropAtOrigin, Duration.zero),
        );

        // Assert
        expect(turn.outcome, GameOutcome.victory);
      },
    );

    test('should_not_change_the_given_state_when_a_turn_is_played', () {
      // Arrange
      final rules = rulesWith();
      final before = rules.initialState();

      // Act
      final result = rules.playTurn(before, dropAtOrigin, Duration.zero);

      // Assert
      expect(result.isSuccess, isTrue);
      expect(occupiedCells(before.board()), isEmpty);
    });
  });
}
