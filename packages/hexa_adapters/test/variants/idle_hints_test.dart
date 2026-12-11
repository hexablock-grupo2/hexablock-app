import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/hinted_states.dart';
import '../support/variant_fixtures.dart';

/// What the tests check in every game, whatever its types are.
final class _Game {
  const _Game({required this.name, required this.hints, required this.visit});

  final String name;

  /// The module's own hint mapper.
  final Object hints;

  /// Plays seeded states and answers what is wrong with the hints seen, and
  /// how many of them showed something.
  final Future<({List<String> problems, int shown})> Function() visit;
}

_Game _gameOf<
  TCell extends Object,
  TMove extends Object,
  TState extends IGameState<TCell>,
  TPiece extends Object
>(
  VariantFixture<TCell, TMove, TState, TPiece> fixture,
  IVariantModule<TCell, TMove, TState, TPiece> module,
) => _Game(
  name: fixture.name,
  hints: module.hints(),
  visit: () async {
    final problems = <String>[];
    var shown = 0;
    final board = BoardViewMapper<TCell>(module.cells());
    await visitHintedStates(fixture, module, (seen) {
      final hint = seen.hint;
      shown += hint.isNone ? 0 : 1;
      final tray = module.panel().toPanel(seen.state, const Optional.empty());
      final cells = {
        for (final cell in board.map(seen.state.board()).cells)
          (cell.q, cell.r),
      };
      if (hint.wiggle case Present(value: final index)) {
        if (index < 0 || index >= tray.tray.items.length) {
          problems.add('the tray has no item $index');
        }
      }
      for (final cell in hint.glow) {
        if (!cells.contains(cell)) {
          problems.add('$cell is not on the board');
        }
      }
      for (final swipe in hint.swipes) {
        if (swipe < 0 || swipe > 5) {
          problems.add('$swipe is not one of the six directions');
        }
      }
      if (hint.swipes.toSet().length != hint.swipes.length) {
        problems.add('a direction is hinted twice');
      }
      if (module.hints().toHint(seen.state, seen.allowed) != hint) {
        problems.add('the hint changed when it was asked again');
      }
    });
    return (problems: problems, shown: shown);
  },
);

List<_Game> _games() => [
  _gameOf(linesFixture(), const HexaLinesModule()),
  _gameOf(mergeFixture(), const HexaMergeModule()),
  _gameOf(sortFixture(), const HexaSortModule()),
  _gameOf(fitFixture(), const HexaFitModule()),
];

void main() {
  for (final game in _games()) {
    group(game.name, () {
      test('should_have_its_own_hint_when_the_module_is_asked', () {
        // Arrange / Act
        final hints = game.hints;

        // Assert
        expect(hints, isNot(isA<NoIdleHint<Object?>>()));
      });

      test(
        'should_hint_within_the_game_when_two_hundred_states_are_played',
        () async {
          // Arrange / Act
          final seen = await game.visit();

          // Assert
          expect(seen.problems, isEmpty);
          expect(seen.shown, greaterThan(0));
        },
      );
    });
  }

  group('a variant without a hint', () {
    test('should_show_nothing_when_the_variant_has_no_hint', () {
      // Arrange
      const hints = NoIdleHint<SortState>();
      final state = sortFixture().stateAfter(1, 1);

      // Act
      final hint = hints.toHint(
        state,
        AllowedGestures(allowed: {const PlaceTrayItem(0, 0, 0)}),
      );

      // Assert
      expect(hint, IdleHint.none);
      expect(hint.isNone, isTrue);
    });
  });

  group('IdleHint', () {
    test('should_be_equal_when_every_part_is_equal', () {
      // Arrange
      const a = IdleHint(
        wiggle: Optional.of(1),
        glow: [(0, 1)],
        swipes: [2],
        pulseTurns: true,
      );
      const b = IdleHint(
        wiggle: Optional.of(1),
        glow: [(0, 1)],
        swipes: [2],
        pulseTurns: true,
      );

      // Act / Assert
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.isNone, isFalse);
    });

    test('should_differ_when_one_part_differs', () {
      // Arrange
      const base = IdleHint(glow: [(0, 1)]);

      // Act / Assert
      expect(base, isNot(const IdleHint(glow: [(1, 0)])));
      expect(base, isNot(const IdleHint(glow: [(0, 1)], pulseTurns: true)));
      expect(base, isNot(const IdleHint(glow: [(0, 1)], swipes: [0])));
      expect(
        base,
        isNot(const IdleHint(glow: [(0, 1)], wiggle: Optional.of(0))),
      );
    });
  });
}
