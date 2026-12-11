import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexablock_app/frameworks/rendering/animated_board_painter.dart';
import 'package:hexablock_app/frameworks/rendering/hex_board_painter.dart';
import 'package:hexablock_app/frameworks/rendering/hex_layout.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/paint_to_pixels.dart';

const Size _box = Size(240, 120);

const _red = CellView(q: 0, r: 0, color: Optional.of('red'));
const _blue = CellView(q: 2, r: 0, color: Optional.of('blue'));

/// Three cells in a row.
const _empty = BoardView([
  CellView(q: 0, r: 0),
  CellView(q: 1, r: 0),
  CellView(q: 2, r: 0),
]);
const _redOnTheLeft = BoardView([
  _red,
  CellView(q: 1, r: 0),
  CellView(q: 2, r: 0),
]);
const _blueOnTheRight = BoardView([
  CellView(q: 0, r: 0),
  CellView(q: 1, r: 0),
  _blue,
]);

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

HexLayout get _layout => HexBoardPainter.layoutFor(_empty, _box);

Future<RenderedPixels> _painted(
  WidgetTester tester,
  TurnAnimation turn, {
  required int at,
  BoardView before = _empty,
  BoardView after = _empty,
  bool lessMotion = false,
  int margin = 0,
}) => paintToPixels(
  tester,
  AnimatedBoardPainter(
    before: before,
    after: after,
    turn: turn,
    time: AlwaysStoppedAnimation(_ms(at)),
    theme: HexaTheme.dark,
    layout: _layout,
    lessMotion: lessMotion,
  ),
  _box,
  margin: margin,
);

/// What the board looks like when nothing moves.
Future<RenderedPixels> _atRest(
  WidgetTester tester,
  BoardView board, {
  int margin = 0,
}) => paintToPixels(
  tester,
  HexBoardPainter(board: board, theme: HexaTheme.dark, layout: _layout),
  _box,
  margin: margin,
);

/// One effect of 100 ms on the cell on the left.
TurnAnimation _effect(CellMotion motion, {bool burst = false}) => TurnAnimation(
  length: _ms(200),
  effects: [
    CellEffect(
      q: 0,
      r: 0,
      motion: motion,
      start: Duration.zero,
      length: _ms(100),
      burst: burst,
    ),
  ],
);

/// A flight of 100 ms of the red piece from left to right.
TurnAnimation _flight(FlightPath path, {int toQ = 2}) => TurnAnimation(
  length: _ms(200),
  flights: [
    Flight(
      look: _red,
      toQ: toQ,
      toR: 0,
      path: path,
      start: Duration.zero,
      length: _ms(100),
    ),
  ],
);

void main() {
  group('the board', () {
    final turn = TurnAnimation(
      length: _ms(300),
      looks: [
        LookChange(at: Duration.zero, look: const CellView(q: 0, r: 0)),
        LookChange(at: _ms(100), look: _blue),
      ],
    );

    for (final (name, at, expected) in [
      ('only_the_first_change_when_the_second_is_not_due', 50, _empty),
      ('both_changes_when_both_are_due', 100, _blueOnTheRight),
      ('the_real_board_when_it_is_over', 300, _redOnTheLeft),
    ]) {
      testWidgets('should_show_$name', (tester) async {
        // Arrange
        final still = await _atRest(tester, expected);

        // Act
        final pixels = await _painted(
          tester,
          turn,
          at: at,
          before: _redOnTheLeft,
          after: _redOnTheLeft,
        );

        // Assert
        expect(pixels.sameAs(still), isTrue);
      });
    }
  });

  group('cells that move', () {
    for (final motion in CellMotion.values) {
      testWidgets('should_look_different_when_the_motion_is_${motion.name}', (
        tester,
      ) async {
        // Arrange
        final still = await _atRest(tester, _redOnTheLeft);

        // Act
        final pixels = await _painted(
          tester,
          _effect(motion),
          at: 40,
          before: _redOnTheLeft,
        );

        // Assert
        expect(pixels.sameAs(still), isFalse);
      });

      testWidgets(
        'should_not_move_when_animations_are_removed_${motion.name}',
        (tester) async {
          // Arrange
          final still = await _atRest(tester, _redOnTheLeft);

          // Act
          final pixels = await _painted(
            tester,
            _effect(motion),
            at: 40,
            before: _redOnTheLeft,
            lessMotion: true,
          );

          // Assert
          expect(pixels.sameAs(still), isTrue);
        },
      );
    }

    testWidgets('should_be_at_rest_when_the_motion_is_over', (tester) async {
      // Arrange
      final still = await _atRest(tester, _redOnTheLeft);

      // Act
      final pixels = await _painted(
        tester,
        _effect(CellMotion.bump),
        at: 100,
        before: _redOnTheLeft,
      );

      // Assert
      expect(pixels.sameAs(still), isTrue);
    });

    testWidgets('should_show_the_empty_cell_when_the_piece_starts_to_appear', (
      tester,
    ) async {
      // Arrange
      final still = await _atRest(tester, _empty);

      // Act
      final pixels = await _painted(
        tester,
        _effect(CellMotion.appear),
        at: 0,
        before: _redOnTheLeft,
      );

      // Assert
      expect(pixels.sameAs(still), isTrue);
    });
  });

  group('flights', () {
    testWidgets('should_be_halfway_when_half_its_time_is_over', (tester) async {
      // Arrange
      const inTheMiddle = BoardView([
        CellView(q: 0, r: 0),
        CellView(q: 1, r: 0, color: Optional.of('red')),
        CellView(q: 2, r: 0),
      ]);
      final middle = _layout.centerOf(1, 0);
      final still = await _atRest(tester, inTheMiddle);

      // Act
      final pixels = await _painted(tester, _flight(FlightPath.slide), at: 50);

      // Assert
      final (x, y) = (middle.dx.round(), middle.dy.round() - 15);
      expect(pixels.colorAt(x, y), still.colorAt(x, y));
      expect(
        pixels.colorAt(x, y),
        HexaTheme.dark.pieceColors['red']!.toARGB32(),
      );
    });

    testWidgets('should_go_over_the_top_when_it_hops', (tester) async {
      // Arrange
      const margin = 60;
      final top = _layout.centerOf(1, 0) - Offset(0, 1.5 * _layout.size);

      // Act
      final pixels = await _painted(
        tester,
        _flight(FlightPath.hop),
        at: 50,
        margin: margin,
      );

      // Assert
      expect(
        pixels.isDrawn(margin + top.dx.round(), margin + top.dy.round()),
        isTrue,
      );
    });

    testWidgets('should_leave_the_cell_when_it_rises', (tester) async {
      // Arrange
      const margin = 120;
      final above = _layout.centerOf(0, 0) - Offset(0, 1.5 * _layout.size);

      // Act
      final pixels = await _painted(
        tester,
        _flight(FlightPath.rise, toQ: 0),
        at: 80,
        margin: margin,
      );

      // Assert
      expect(
        pixels.isDrawn(margin + above.dx.round(), margin + above.dy.round()),
        isTrue,
      );
    });

    testWidgets('should_start_over_the_chips_below_when_it_leaves_a_pile', (
      tester,
    ) async {
      // Arrange
      const margin = 60;
      TurnAnimation from(int layer) => TurnAnimation(
        length: _ms(200),
        flights: [
          Flight(
            look: _red,
            toQ: 2,
            toR: 0,
            path: FlightPath.hop,
            start: Duration.zero,
            length: _ms(100),
            fromLayer: layer,
          ),
        ],
      );
      final top = _layout.centerOf(0, 0) - Offset(0, 1.2 * _layout.size);
      final (x, y) = (margin + top.dx.round(), margin + top.dy.round());

      // Act
      final low = await _painted(tester, from(0), at: 0, margin: margin);
      final high = await _painted(tester, from(4), at: 0, margin: margin);

      // Assert
      expect(low.isDrawn(x, y), isFalse);
      expect(high.isDrawn(x, y), isTrue);
    });

    for (final (name, at, expected) in [
      ('where_it_was_when_less_than_half_its_time_is_over', 40, _redOnTheLeft),
      (
        'where_it_lands_when_more_than_half_its_time_is_over',
        60,
        BoardView([
          const CellView(q: 0, r: 0),
          const CellView(q: 1, r: 0),
          CellView(q: 2, r: 0, color: _red.color),
        ]),
      ),
    ]) {
      testWidgets('should_jump_and_be_$name', (tester) async {
        // Arrange
        final still = await _atRest(tester, expected);

        // Act
        final pixels = await _painted(
          tester,
          _flight(FlightPath.slide),
          at: at,
          lessMotion: true,
        );

        // Assert
        final left = _layout.centerOf(0, 0);
        final right = _layout.centerOf(2, 0);
        for (final place in [left, right]) {
          final (x, y) = (place.dx.round(), place.dy.round() - 15);
          expect(pixels.colorAt(x, y), still.colorAt(x, y));
        }
      });
    }

    testWidgets('should_not_be_seen_when_it_has_landed', (tester) async {
      // Arrange
      final still = await _atRest(tester, _empty);

      // Act
      final pixels = await _painted(tester, _flight(FlightPath.hop), at: 100);

      // Assert
      expect(pixels.sameAs(still), isTrue);
    });
  });

  group('bursts', () {
    testWidgets('should_still_fly_when_the_animation_is_over', (tester) async {
      // Arrange
      final still = await _atRest(tester, _empty);
      final turn = _effect(CellMotion.pop, burst: true);

      // Act
      final pixels = await _painted(
        tester,
        turn,
        at: 300,
        before: _redOnTheLeft,
      );

      // Assert
      expect(pixels.sameAs(still), isFalse);
    });

    testWidgets('should_not_fly_when_animations_are_removed', (tester) async {
      // Arrange
      final still = await _atRest(tester, _empty);
      final turn = _effect(CellMotion.pop, burst: true);

      // Act
      final pixels = await _painted(
        tester,
        turn,
        at: 300,
        before: _redOnTheLeft,
        lessMotion: true,
      );

      // Assert
      expect(pixels.sameAs(still), isTrue);
    });

    testWidgets('should_look_the_same_when_a_frame_is_drawn_twice', (
      tester,
    ) async {
      // Arrange
      final turn = _effect(CellMotion.pop, burst: true);

      // Act
      final first = await _painted(
        tester,
        turn,
        at: 150,
        before: _redOnTheLeft,
      );
      final second = await _painted(
        tester,
        turn,
        at: 150,
        before: _redOnTheLeft,
      );

      // Assert
      expect(first.sameAs(second), isTrue);
    });

    test('should_last_until_the_last_piece_fell_when_there_is_a_burst', () {
      // Arrange
      final quiet = _effect(CellMotion.pop);
      final loud = _effect(CellMotion.pop, burst: true);

      // Act
      final lengths = [
        AnimatedBoardPainter.lengthOf(quiet),
        AnimatedBoardPainter.lengthOf(loud),
        AnimatedBoardPainter.lengthOf(TurnAnimation.none),
      ];

      // Assert
      expect(lengths, [_ms(200), _ms(420), Duration.zero]);
    });
  });
}
