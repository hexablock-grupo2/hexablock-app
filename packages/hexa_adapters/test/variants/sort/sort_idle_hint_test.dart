import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/hinted_states.dart';
import '../../support/variant_fixtures.dart';

final _hints = const HexaSortModule().hints;

/// A board of seven cells with a stack on each of [tops] and a red stack to
/// place next.
SortState _state(Map<HexCoord, TileColor> tops) {
  var board = HexBoard<ColorStack>.empty(HexagonShape(1));
  for (final MapEntry(:key, :value) in tops.entries) {
    board = board.put(key, ColorStack.of(value, 1));
  }
  return SortState(
    board,
    next: ColorStack.of(TileColor.red, 1),
    goalsDone: 0,
    goalsTarget: 5,
  );
}

IdleHint _hintFor(SortState state, Set<BoardGesture> allowed) =>
    _hints().toHint(state, AllowedGestures(allowed: allowed));

void main() {
  group('SortIdleHint', () {
    test('should_offer_the_cell_with_most_neighbours_of_the_colour', () {
      // Arrange: (0, 0) touches two red stacks, (1, -1) only one
      final state = _state({
        const HexCoord(1, 0): TileColor.red,
        const HexCoord(0, 1): TileColor.red,
      });

      // Act
      final hint = _hintFor(state, {
        const PlaceTrayItem(0, 1, -1),
        const PlaceTrayItem(0, 0, 0),
      });

      // Assert
      expect(hint.wiggle, const Optional.of(0));
      expect(hint.glow, [(0, 0)]);
    });

    test('should_not_count_a_neighbour_of_another_colour', () {
      // Arrange: only blue stacks around the free cells
      final state = _state({
        const HexCoord(1, 0): TileColor.blue,
        const HexCoord(0, 1): TileColor.blue,
      });

      // Act
      final hint = _hintFor(state, {const PlaceTrayItem(0, 0, 0)});

      // Assert: the stack shakes, but no cell lights
      expect(hint.wiggle, const Optional.of(0));
      expect(hint.glow, isEmpty);
    });

    test('should_skip_a_cell_the_game_refuses_when_it_has_most_neighbours', () {
      // Arrange
      final state = _state({
        const HexCoord(1, 0): TileColor.red,
        const HexCoord(0, 1): TileColor.red,
      });

      // Act
      final hint = _hints().toHint(
        state,
        AllowedGestures(
          allowed: {const PlaceTrayItem(0, 1, -1)},
          refused: {const PlaceTrayItem(0, 0, 0)},
        ),
      );

      // Assert
      expect(hint.glow, [(1, -1)]);
    });

    test('should_offer_nothing_when_no_cell_is_allowed', () {
      // Arrange
      final state = _state(const {});

      // Act
      final hint = _hints().toHint(state, const AllowedGestures());

      // Assert
      expect(hint, IdleHint.none);
    });

    test(
      'should_hint_only_moves_the_game_accepts_when_seeded_games_are_played',
      () async {
        // Arrange
        final fixture = sortFixture();
        final problems = <String>[];
        var hinted = 0;

        // Act
        await visitHintedStates(fixture, const HexaSortModule(), (seen) {
          final hint = seen.hint;
          final playable = fixture.candidates(seen.state).any(seen.accepts);
          if (hint.isNone) {
            if (playable) {
              problems.add('no hint, but the stack can be placed');
            }
            return;
          }
          hinted++;
          if (hint.wiggle != const Optional.of(0)) {
            problems.add('the stack is not the one hinted');
          }
          for (final (q, r) in hint.glow) {
            if (!seen.accepts(PlaceStack(HexCoord(q, r)))) {
              problems.add('the game refuses the cell ($q, $r)');
            }
          }
          if (!playable) {
            problems.add('a hint, but the stack cannot be placed');
          }
        });

        // Assert
        expect(problems, isEmpty);
        expect(hinted, greaterThan(0));
      },
    );
  });
}
