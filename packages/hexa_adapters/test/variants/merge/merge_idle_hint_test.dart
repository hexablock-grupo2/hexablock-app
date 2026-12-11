import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/hinted_states.dart';
import '../../support/variant_fixtures.dart';

final _hints = const HexaMergeModule().hints;

final _state = MergeState(HexBoard<NumberTile>.empty(HexagonShape(1)));

void main() {
  group('MergeIdleHint', () {
    test('should_point_at_the_swipes_the_game_allows', () {
      // Arrange
      final allowed = AllowedGestures(
        allowed: {const Swipe.sixth(0), const Swipe.sixth(3)},
        refused: {const Swipe.sixth(1), const Swipe.sixth(2)},
      );

      // Act
      final hint = _hints().toHint(_state, allowed);

      // Assert: directions the game was not asked about are left out
      expect(hint.swipes, [0, 3]);
      expect(hint.wiggle.isPresent, isFalse);
      expect(hint.glow, isEmpty);
      expect(hint.pulseTurns, isFalse);
    });

    test('should_point_at_nothing_when_no_swipe_is_allowed', () {
      // Arrange
      final allowed = AllowedGestures(
        refused: {for (var n = 0; n < 6; n++) Swipe.sixth(n)},
      );

      // Act
      final hint = _hints().toHint(_state, allowed);

      // Assert
      expect(hint, IdleHint.none);
    });

    test('should_point_at_nothing_when_the_game_was_not_asked', () {
      // Arrange / Act
      final hint = _hints().toHint(_state, const AllowedGestures());

      // Assert
      expect(hint, IdleHint.none);
    });

    test(
      'should_hint_only_moves_the_game_accepts_when_seeded_games_are_played',
      () async {
        // Arrange
        final problems = <String>[];
        var hinted = 0;

        // Act
        await visitHintedStates(mergeFixture(), const HexaMergeModule(), (
          seen,
        ) {
          if (!seen.hint.isNone) {
            hinted++;
          }
          for (var n = 0; n < HexDirection.values.length; n++) {
            final accepted = seen.accepts(Slide(HexDirection.values[n]));
            if (accepted != seen.hint.swipes.contains(n)) {
              problems.add(
                accepted
                    ? 'direction $n moves something but is not hinted'
                    : 'direction $n moves nothing but is hinted',
              );
            }
          }
        });

        // Assert
        expect(problems, isEmpty);
        expect(hinted, greaterThan(0));
      },
    );
  });
}
