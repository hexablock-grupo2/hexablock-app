import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/lines/lines_cell_view_mapper.dart';
import 'package:hexa_adapters/src/variants/lines/lines_turn_animations.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../../support/animated_turns.dart';
import '../../support/variant_fixtures.dart';

final class _UnknownEvent extends GameEvent {
  const _UnknownEvent();

  @override
  String name() => 'something-new';
}

const _board = BoardViewMapper<TileColor>(LinesCellViewMapper());
const _animations = LinesTurnAnimations(_board);

LinesState _state(Iterable<HexCoord> cells) {
  var board = HexBoard<TileColor>.empty(HexagonShape(2));
  for (final at in cells) {
    board = board.put(at, TileColor.red);
  }
  return LinesState(board, const [], streak: 0);
}

HexLine _row() =>
    HexLine(HexAxis.r, [for (var q = -2; q <= 2; q++) HexCoord(q, 0)]);

HexLine _column() =>
    HexLine(HexAxis.q, [for (var r = -2; r <= 2; r++) HexCoord(0, r)]);

/// One turn, with the events written by hand, and how it is shown.
typedef _Turn = ({
  LinesState before,
  List<GameEvent> events,
  LinesState after,
  TurnAnimation animation,
});

_Turn _turn(
  Iterable<HexCoord> before,
  List<GameEvent> events,
  Iterable<HexCoord> after,
) {
  final from = _state(before);
  final to = _state(after);
  return (
    before: from,
    events: events,
    after: to,
    animation: _animations.toAnimation(from, events, to),
  );
}

List<String> _problems(_Turn turn) => problemsIn([
  (
    before: _board.map(turn.before.board()),
    events: turn.events,
    animation: turn.animation,
    after: _board.map(turn.after.board()),
  ),
], sounds: _animations.sounds());

PiecePlaced _placed(List<HexCoord> cells) => PiecePlaced(
  cells.length,
  at: cells,
  color: const Optional.of(TileColor.red),
);

/// A pair of cells is placed and no line is full.
_Turn _noLine() {
  final cells = [const HexCoord(0, 0), const HexCoord(1, 0)];
  return _turn(const [], [_placed(cells)], cells);
}

/// The last cell of a row is placed: the row clears and the board is empty
/// again, as before.
_Turn _oneLine() {
  final row = _row();
  final rest = row.cells.where((at) => at.q != 0).toList();
  return _turn(rest, [
    _placed(const [HexCoord(0, 0)]),
    LineCleared([row], 5),
  ], const []);
}

/// The cell where a row and a column cross is placed: both clear.
_Turn _twoLines() {
  final row = _row();
  final column = _column();
  final rest = {...row.cells, ...column.cells}..remove(const HexCoord(0, 0));
  return _turn(rest, [
    _placed(const [HexCoord(0, 0)]),
    LineCleared([row, column], 9),
  ], const []);
}

void main() {
  group('LinesTurnAnimations', () {
    test('should_drop_and_squash_each_cell_when_a_piece_is_placed', () {
      // Arrange
      final turn = _noLine();

      // Act
      final animation = turn.animation;

      // Assert
      expect(animation.looks, hasLength(2));
      expect(animation.looks.every((look) => look.at == Duration.zero), isTrue);
      expect(animation.looks.first.look.color, const Optional.of('red'));
      expect(
        [for (final effect in animation.effects) effect.motion],
        [
          CellMotion.drop,
          CellMotion.squash,
          CellMotion.drop,
          CellMotion.squash,
        ],
      );
      expect(animation.cues, [
        const SoundCue(
          at: Duration(milliseconds: 120),
          sound: 'place',
          buzz: Buzz.light,
        ),
      ]);
      expect(animation.length, const Duration(milliseconds: 240));
      expect(_problems(turn), isEmpty);
    });

    test('should_show_the_points_on_the_piece_when_no_line_is_cleared', () {
      // Arrange
      final turn = _noLine();

      // Act
      final spot = turn.animation.pointsAt;

      // Assert
      expect(
        spot,
        const Optional.of(
          PointsSpot(at: Duration(milliseconds: 140), q: 1, r: 0),
        ),
      );
    });

    test('should_show_the_piece_first_when_it_completes_a_line', () {
      // Arrange
      final turn = _oneLine();

      // Act
      final looks = [
        for (final change in turn.animation.looks)
          if (change.look.q == 0 && change.look.r == 0) change,
      ];
      final firstFlash = turn.animation.effects.firstWhere(
        (effect) => effect.motion == CellMotion.flash,
      );

      // Assert: red at the start, empty only after it has flashed and popped
      expect(looks, hasLength(2));
      expect(looks.first.at, Duration.zero);
      expect(looks.first.look.color, const Optional.of('red'));
      expect(looks.first.at, lessThan(firstFlash.start));
      expect(looks.last.look.color, const Optional<String>.empty());
      expect(looks.last.at, const Duration(milliseconds: 330 + 2 * 30 + 270));
      expect(_problems(turn), isEmpty);
    });

    test('should_flash_then_burst_each_cell_in_order_when_a_line_clears', () {
      // Arrange
      final turn = _oneLine();

      // Act
      final pops = [
        for (final effect in turn.animation.effects)
          if (effect.motion == CellMotion.pop) effect,
      ];

      // Assert
      expect(pops, hasLength(5));
      expect(pops.every((effect) => effect.burst), isTrue);
      expect([for (final pop in pops) pop.q], [-2, -1, 0, 1, 2]);
      expect(
        [for (final pop in pops) pop.start.inMilliseconds],
        [430, 460, 490, 520, 550],
      );
    });

    test('should_play_a_step_for_every_second_cell_when_a_line_clears', () {
      // Arrange
      final turn = _oneLine();

      // Act
      final cues = [
        for (final cue in turn.animation.cues)
          (cue.at.inMilliseconds, cue.sound),
      ];

      // Assert
      expect(cues, [
        (120, 'place'),
        (390, 'step-1'),
        (450, 'step-2'),
        (510, 'step-3'),
        (560, 'complete'),
      ]);
    });

    test('should_stay_on_step_eight_when_a_chain_is_longer', () {
      // Arrange: four lines of five cells make ten steps
      final lines = [
        for (var r = 0; r < 4; r++)
          HexLine(HexAxis.r, [for (var q = 0; q < 5; q++) HexCoord(q, r)]),
      ];
      final turn = _turn(const [], [LineCleared(lines, 20)], const []);

      // Act
      final steps = [
        for (final cue in turn.animation.cues)
          if (cue.sound.startsWith('step')) cue.sound,
      ];

      // Assert
      expect(steps, hasLength(10));
      expect(steps.skip(7), ['step-8', 'step-8', 'step-8']);
    });

    test('should_burst_a_shared_cell_once_when_two_lines_cross', () {
      // Arrange
      final turn = _twoLines();

      // Act
      final pops = [
        for (final effect in turn.animation.effects)
          if (effect.motion == CellMotion.pop) (effect.q, effect.r),
      ];

      // Assert
      expect(pops, hasLength(9));
      expect(pops.toSet(), hasLength(9));
      expect(_problems(turn), isEmpty);
    });

    test('should_continue_the_steps_in_the_second_line_when_two_clear', () {
      // Arrange
      final turn = _twoLines();

      // Act
      final steps = [
        for (final cue in turn.animation.cues)
          if (cue.sound.startsWith('step')) cue.sound,
      ];

      // Assert
      expect(steps, ['step-1', 'step-2', 'step-3', 'step-5', 'step-6']);
    });

    test('should_clear_faster_when_more_than_nine_cells_go', () {
      // Arrange
      final cells = [for (var i = 0; i < 10; i++) HexCoord(i - 5, 0)];
      final line = HexLine(HexAxis.r, cells);
      final turn = _turn(const [], [
        const _UnknownEvent(),
        LineCleared([line], 10),
      ], const []);

      // Act
      final starts = [
        for (final effect in turn.animation.effects)
          if (effect.motion == CellMotion.flash) effect.start.inMilliseconds,
      ];

      // Assert
      expect(starts.take(3), [330, 350, 370]);
    });

    test('should_show_the_points_on_the_first_line_when_lines_clear', () {
      // Arrange
      final turn = _oneLine();

      // Act
      final spot = turn.animation.pointsAt;

      // Assert
      expect(
        spot,
        const Optional.of(
          PointsSpot(at: Duration(milliseconds: 420), q: 0, r: 0),
        ),
      );
    });

    test('should_show_nothing_when_the_events_are_unknown', () {
      // Arrange
      final state = _state(const []);

      // Act
      final animation = _animations.toAnimation(state, const [
        _UnknownEvent(),
      ], state);

      // Assert
      expect(animation, TurnAnimation.none);
    });

    test('should_not_throw_when_the_piece_has_no_colour', () {
      // Arrange
      final state = _state(const []);

      // Act
      final animation = _animations.toAnimation(state, const [
        PiecePlaced(2, at: [HexCoord(0, 0), HexCoord(9, 9)]),
      ], state);

      // Assert
      expect(animation.looks, isEmpty);
    });

    test('should_list_the_sounds_its_cues_play_when_asked', () {
      // Arrange
      final turns = [_noLine(), _oneLine(), _twoLines()];

      // Act
      final heard = {
        for (final turn in turns)
          for (final cue in turn.animation.cues) cue.sound,
      };

      // Assert
      expect(_animations.sounds(), containsAll(heard));
    });
  });

  group('LinesTurnAnimations over a whole game', () {
    test('should_end_on_the_real_board_when_two_hundred_turns_are_played', () {
      // Arrange
      final turns = animatedTurns(
        linesFixture(),
        cells: const LinesCellViewMapper(),
        animations: _animations,
      );

      // Act
      final problems = problemsIn(turns, sounds: _animations.sounds());

      // Assert: it also saw a piece and a cleared line, or it could pass empty
      final animations = [for (final turn in turns) turn.animation];
      expect(turns, hasLength(200));
      expect(
        eventNamesOf(turns),
        containsAll(const {'piece-placed', 'line-cleared'}),
      );
      expect(
        animations.any(
          (a) => a.effects.any((effect) => effect.motion == CellMotion.drop),
        ),
        isTrue,
      );
      expect(
        animations.any(
          (a) => a.effects.any(
            (effect) => effect.motion == CellMotion.pop && effect.burst,
          ),
        ),
        isTrue,
      );
      expect(
        animations.any((a) => a.cues.any((cue) => cue.sound == 'complete')),
        isTrue,
      );
      expect(problems, isEmpty);
    });
  });
}
