import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/fit/fit_tray.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/hinted_states.dart';
import '../../support/variant_fixtures.dart';

final _hints = const HexaFitModule().hints;

void main() {
  group('FitIdleHint', () {
    test('should_shake_the_first_piece_and_pulse_the_turns', () {
      // Arrange
      final state = fitFixture().stateAfter(1, 0);

      // Act
      final hint = _hints().toHint(state, const AllowedGestures());

      // Assert
      expect(hint, const IdleHint(wiggle: Optional.of(0), pulseTurns: true));
    });

    test('should_give_the_same_hint_when_asked_twice', () {
      // Arrange
      final state = fitFixture().stateAfter(1, 2);

      // Act
      final first = _hints().toHint(state, const AllowedGestures());
      final second = _hints().toHint(state, const AllowedGestures());

      // Assert
      expect(second, first);
    });

    test('should_offer_nothing_when_every_piece_is_on_the_figure', () {
      // Arrange
      final state = FitState(
        HexBoard<PieceId>.empty(HexagonShape(1)),
        pieces: const [],
      );

      // Act
      final hint = _hints().toHint(state, const AllowedGestures());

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
        await visitHintedStates(fitFixture(), const HexaFitModule(), (seen) {
          final tray = fitTray(seen.state);
          final hint = seen.hint;
          if (tray.isEmpty || hint.isNone) {
            return;
          }
          hinted++;
          final wiggle = hint.wiggle;
          if (wiggle is! Present<int> || !hint.pulseTurns) {
            problems.add('the piece and its turn buttons are not both hinted');
            return;
          }
          final piece = tray[wiggle.value].id;
          for (final direction in RotationDirection.values) {
            if (!seen.accepts(RotateFitPiece(piece, direction))) {
              problems.add('the game refuses to turn the hinted piece');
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
