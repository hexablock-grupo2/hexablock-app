import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/hinted_states.dart';
import '../../support/variant_fixtures.dart';

final _hints = const HexaLinesModule().hints;

ColoredPiece _dot() => ColoredPiece(Piece([HexCoord.origin]), TileColor.red);

/// A board of seven cells with [filled] taken and a tray of [tray] dots.
LinesState _state(Iterable<HexCoord> filled, {int tray = 1}) {
  var board = HexBoard<TileColor>.empty(HexagonShape(1));
  for (final at in filled) {
    board = board.put(at, TileColor.red);
  }
  return LinesState(board, [for (var i = 0; i < tray; i++) _dot()], streak: 0);
}

IdleHint _hintFor(LinesState state, Set<BoardGesture> allowed) =>
    _hints().toHint(state, AllowedGestures(allowed: allowed));

void main() {
  group('LinesIdleHint', () {
    test('should_offer_the_spot_that_completes_a_line_when_one_is_allowed', () {
      // Arrange: the row r = 0 lacks only (1, 0)
      final state = _state(const [HexCoord(-1, 0), HexCoord(0, 0)]);

      // Act
      final hint = _hintFor(state, {
        const PlaceTrayItem(0, 0, 1),
        const PlaceTrayItem(0, 1, 0),
      });

      // Assert
      expect(hint.wiggle, const Optional.of(0));
      expect(hint.glow, [(1, 0)]);
    });

    test('should_offer_the_piece_that_completes_a_line_when_it_is_second', () {
      // Arrange
      final state = _state(const [HexCoord(-1, 0), HexCoord(0, 0)], tray: 2);

      // Act
      final hint = _hintFor(state, {
        const PlaceTrayItem(0, 0, 1),
        const PlaceTrayItem(1, 1, 0),
      });

      // Assert
      expect(hint.wiggle, const Optional.of(1));
      expect(hint.glow, [(1, 0)]);
    });

    test('should_offer_the_spot_nearest_the_centre_when_no_line_is_made', () {
      // Arrange
      final state = _state(const []);

      // Act
      final hint = _hintFor(state, {
        const PlaceTrayItem(0, 1, 0),
        const PlaceTrayItem(0, 0, 0),
      });

      // Assert
      expect(hint.glow, [(0, 0)]);
    });

    test('should_ignore_a_spot_the_game_refuses_when_it_would_be_best', () {
      // Arrange: (1, 0) would complete the row, but is refused
      final state = _state(const [HexCoord(-1, 0), HexCoord(0, 0)]);

      // Act
      final hint = _hints().toHint(
        state,
        AllowedGestures(
          allowed: {const PlaceTrayItem(0, 0, 1)},
          refused: {const PlaceTrayItem(0, 1, 0)},
        ),
      );

      // Assert
      expect(hint.glow, [(0, 1)]);
    });

    test('should_offer_nothing_when_no_move_is_allowed', () {
      // Arrange
      final state = _state(const []);

      // Act
      final hint = _hints().toHint(state, const AllowedGestures());

      // Assert
      expect(hint, IdleHint.none);
    });

    test(
      'should_ignore_a_piece_that_is_not_in_the_tray_when_it_is_allowed',
      () {
        // Arrange
        final state = _state(const []);

        // Act
        final hint = _hintFor(state, {const PlaceTrayItem(3, 0, 0)});

        // Assert
        expect(hint, IdleHint.none);
      },
    );

    test(
      'should_hint_only_moves_the_game_accepts_when_seeded_games_are_played',
      () async {
        // Arrange
        final fixture = linesFixture();
        final problems = <String>[];
        var hinted = 0;

        // Act
        await visitHintedStates(fixture, const HexaLinesModule(), (seen) {
          final hint = seen.hint;
          final playable = fixture.candidates(seen.state).any(seen.accepts);
          if (hint.isNone) {
            if (playable) {
              problems.add('no hint, but a piece can be placed');
            }
            return;
          }
          hinted++;
          final Optional<int> wiggle = hint.wiggle;
          if (wiggle is! Present<int>) {
            problems.add('no piece is hinted');
            return;
          }
          final shape = seen.state.tray[wiggle.value].shape;
          final lit = hint.glow.toSet();
          final anchors = {
            for (final (q, r) in hint.glow)
              for (final part in shape.placedAt(HexCoord.origin))
                HexCoord(q - part.q, r - part.r),
          };
          bool coversTheGlow(HexCoord anchor) {
            final cells = shape.placedAt(anchor);
            return cells.length == lit.length &&
                cells.every((cell) => lit.contains((cell.q, cell.r)));
          }

          final accepted = anchors.any(
            (anchor) =>
                coversTheGlow(anchor) &&
                seen.accepts(PlacePiece(wiggle.value, anchor)),
          );
          if (!accepted) {
            problems.add('the game refuses the hinted placement');
          }
        });

        // Assert
        expect(problems, isEmpty);
        expect(hinted, greaterThan(0));
      },
    );
  });
}
