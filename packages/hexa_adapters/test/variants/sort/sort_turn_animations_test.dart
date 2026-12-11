import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/sort/sort_cell_view_mapper.dart';
import 'package:hexa_adapters/src/variants/sort/sort_turn_animations.dart';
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

const _board = BoardViewMapper<ColorStack>(SortCellViewMapper());
const _animations = SortTurnAnimations(_board);

const _centre = HexCoord(0, 0);
const _east = HexCoord(1, 0);
const _west = HexCoord(-1, 0);

ColorStack _stack(TileColor under, TileColor top, int run) =>
    ColorStack([under, for (var i = 0; i < run; i++) top]);

SortState _state(Map<HexCoord, ColorStack> stacks, ColorStack next) {
  var board = HexBoard<ColorStack>.empty(HexagonShape(2));
  stacks.forEach((at, stack) => board = board.put(at, stack));
  return SortState(board, next: next, goalsDone: 0, goalsTarget: 5);
}

/// One turn, with the events written by hand, and how it is shown.
typedef _Turn = ({
  SortState before,
  List<GameEvent> events,
  SortState after,
  TurnAnimation animation,
});

_Turn _turn(
  SortState before,
  List<GameEvent> events,
  Map<HexCoord, ColorStack> after,
) {
  final next = _state(after, before.next);
  return (
    before: before,
    events: events,
    after: next,
    animation: _animations.toAnimation(before, events, next),
  );
}

/// What is wrong with [turn], or nothing.
List<String> _problems(_Turn turn) => problemsIn([
  (
    before: _board.map(turn.before.board()),
    events: turn.events,
    animation: turn.animation,
    after: _board.map(turn.after.board()),
  ),
], sounds: _animations.sounds());

/// Three red chips hop from the east onto the stack just placed.
_Turn _threeChipsHop() => _turn(
  _state({
    _east: _stack(TileColor.green, TileColor.red, 3),
  }, _stack(TileColor.blue, TileColor.red, 4)),
  [
    const StackPlaced(_centre),
    const StackMerged(_east, _centre, TileColor.red, 3),
  ],
  {
    _centre: _stack(TileColor.blue, TileColor.red, 7),
    _east: ColorStack.of(TileColor.green, 1),
  },
);

/// Two links of three chips fill the stack just placed with ten red chips,
/// and the ten leave.
_Turn _tenAreCompleted() => _turn(
  _state({
    _east: _stack(TileColor.green, TileColor.red, 3),
    _west: _stack(TileColor.yellow, TileColor.red, 3),
  }, _stack(TileColor.blue, TileColor.red, 4)),
  [
    const StackPlaced(_centre),
    const StackMerged(_east, _centre, TileColor.red, 3),
    const StackMerged(_west, _centre, TileColor.red, 3),
    const StackCompleted(_centre, TileColor.red),
  ],
  {
    _centre: ColorStack.of(TileColor.blue, 1),
    _east: ColorStack.of(TileColor.green, 1),
    _west: ColorStack.of(TileColor.yellow, 1),
  },
);

/// [links] links, each of one red chip, from the east onto the new stack.
_Turn _longChain(int links) => _turn(
  _state({
    _east: _stack(TileColor.green, TileColor.red, links + 1),
  }, ColorStack.of(TileColor.red, 1)),
  [
    const StackPlaced(_centre),
    for (var i = 0; i < links; i++)
      const StackMerged(_east, _centre, TileColor.red, 1),
  ],
  {
    _centre: ColorStack.of(TileColor.red, 1 + links),
    _east: _stack(TileColor.green, TileColor.red, 1),
  },
);

void main() {
  group('SortTurnAnimations', () {
    test('should_fly_each_chip_when_a_stack_moves', () {
      // Arrange
      final turn = _threeChipsHop();

      // Act
      final flights = turn.animation.flights;

      // Assert
      expect(flights, hasLength(3));
      for (final (chip, flight) in flights.indexed) {
        expect(flight.path, FlightPath.hop);
        expect((flight.look.q, flight.look.r), (1, 0));
        expect(flight.look.layers, ['red']);
        expect((flight.toQ, flight.toR), (0, 0));
        expect(flight.start, Duration(milliseconds: 330 + chip * 85));
        expect(flight.length, const Duration(milliseconds: 190));
        expect(flight.fromLayer, 3 - chip);
        expect(flight.toLayer, 5 + chip);
      }
    });

    test('should_play_a_step_when_each_chip_lands', () {
      // Arrange
      final turn = _threeChipsHop();

      // Act
      final cues = [
        for (final cue in turn.animation.cues)
          (cue.at.inMilliseconds, cue.sound),
      ];

      // Assert
      expect(cues, [
        (120, 'place'),
        (520, 'step-1'),
        (605, 'step-2'),
        (690, 'step-3'),
      ]);
    });

    test('should_drop_the_stack_first_when_it_is_placed', () {
      // Arrange
      final turn = _threeChipsHop();

      // Act
      final animation = turn.animation;

      // Assert
      expect(
        animation.effects.first,
        const CellEffect(
          q: 0,
          r: 0,
          motion: CellMotion.drop,
          start: Duration.zero,
          length: Duration(milliseconds: 130),
        ),
      );
      expect(animation.looks.first.at, Duration.zero);
      expect(animation.looks.first.look.layers, [
        'blue',
        'red',
        'red',
        'red',
        'red',
      ]);
      expect(animation.cues.first.buzz, Buzz.light);
    });

    test('should_show_the_points_once_when_the_chain_scores', () {
      // Arrange
      final turn = _tenAreCompleted();

      // Act
      final spot = turn.animation.pointsAt;

      // Assert: on the completed stack, as its sound is heard
      final heard = turn.animation.cues.firstWhere(
        (cue) => cue.sound == 'complete',
      );
      expect(spot, Optional.of(PointsSpot(at: heard.at, q: 0, r: 0)));
    });

    test('should_show_no_points_when_only_a_stack_is_placed', () {
      // Arrange
      final turn = _turn(
        _state({}, ColorStack.of(TileColor.red, 2)),
        [const StackPlaced(_centre)],
        {_centre: ColorStack.of(TileColor.red, 2)},
      );

      // Act
      final animation = turn.animation;

      // Assert
      expect(animation.pointsAt, const Optional<PointsSpot>.empty());
      expect(animation.flights, isEmpty);
      expect(animation.length, const Duration(milliseconds: 130));
      expect(_problems(turn), isEmpty);
    });

    test('should_go_faster_when_the_chain_is_long', () {
      // Arrange
      final turn = _longChain(7);

      // Act
      final lengths = [
        for (final flight in turn.animation.flights) flight.length,
      ];

      // Assert: each link is faster, down to 0.45 of the first
      expect(lengths[1], lessThan(lengths[0]));
      expect(lengths[2], lessThan(lengths[1]));
      expect(lengths[5], const Duration(microseconds: 85500));
      expect(lengths[6], lengths[5]);
    });

    test('should_stay_on_step_eight_when_a_chain_is_longer', () {
      // Arrange
      final turn = _turn(
        _state({
          _east: _stack(TileColor.green, TileColor.red, 10),
        }, ColorStack.of(TileColor.red, 1)),
        [
          const StackPlaced(_centre),
          const StackMerged(_east, _centre, TileColor.red, 10),
        ],
        {
          _centre: ColorStack.of(TileColor.red, 11),
          _east: ColorStack.of(TileColor.green, 1),
        },
      );

      // Act
      final steps = [
        for (final cue in turn.animation.cues)
          if (cue.sound.startsWith('step')) cue.sound,
      ];

      // Assert
      expect(steps, hasLength(10));
      expect(steps.take(8), [for (var i = 1; i <= 8; i++) 'step-$i']);
      expect(steps.skip(7), ['step-8', 'step-8', 'step-8']);
    });

    test('should_rise_ten_chips_when_a_stack_is_completed', () {
      // Arrange
      final turn = _tenAreCompleted();

      // Act
      final rises = [
        for (final flight in turn.animation.flights)
          if (flight.path == FlightPath.rise) flight,
      ];
      final complete = turn.animation.cues.firstWhere(
        (cue) => cue.sound == 'complete',
      );

      // Assert
      expect(rises, hasLength(10));
      for (final (chip, flight) in rises.indexed) {
        expect((flight.look.q, flight.look.r), (0, 0));
        expect((flight.toQ, flight.toR), (0, 0));
        expect(flight.fromLayer, 10 - chip);
        expect(flight.length, const Duration(milliseconds: 230));
        expect(flight.start, greaterThan(complete.at));
      }
      expect(complete.buzz, Buzz.medium);
      expect(
        turn.animation.effects.where((effect) => effect.burst),
        hasLength(4),
      );
      expect(_problems(turn), isEmpty);
    });

    test('should_end_on_the_real_board_when_every_step_is_applied', () {
      // Arrange
      final turns = [_threeChipsHop(), _tenAreCompleted(), _longChain(7)];

      // Act
      final problems = [for (final turn in turns) ..._problems(turn)];

      // Assert
      expect(problems, isEmpty);
    });

    test('should_show_nothing_when_the_events_are_unknown', () {
      // Arrange
      final state = _state({}, ColorStack.of(TileColor.red, 1));

      // Act
      final animation = _animations.toAnimation(state, const [
        _UnknownEvent(),
      ], state);

      // Assert
      expect(animation, TurnAnimation.none);
    });

    test('should_not_throw_when_the_events_name_cells_with_no_stack', () {
      // Arrange
      final state = _state({}, ColorStack.of(TileColor.red, 1));

      // Act
      final animation = _animations.toAnimation(state, const [
        StackMerged(_east, _centre, TileColor.red, 3),
        StackCompleted(_west, TileColor.red),
        StackPlaced(HexCoord(9, 9)),
      ], state);

      // Assert
      expect(animation.flights, isEmpty);
    });

    test('should_list_the_sounds_its_cues_play_when_asked', () {
      // Arrange
      final turns = [_threeChipsHop(), _tenAreCompleted()];

      // Act
      final heard = {
        for (final turn in turns)
          for (final cue in turn.animation.cues) cue.sound,
      };

      // Assert
      expect(_animations.sounds(), containsAll(heard));
      expect(_animations.sounds(), hasLength(10));
    });
  });

  group('SortTurnAnimations over a whole game', () {
    test('should_end_on_the_real_board_when_two_hundred_turns_are_played', () {
      // Arrange
      final turns = animatedTurns(
        sortFixture(),
        cells: const SortCellViewMapper(),
        animations: _animations,
      );

      // Act
      final problems = problemsIn(turns, sounds: _animations.sounds());

      // Assert: it also saw every kind of step, or it could pass empty
      expect(turns, hasLength(200));
      expect(
        eventNamesOf(turns),
        containsAll(const {'stack-placed', 'stack-merged', 'stack-completed'}),
      );
      final animations = [for (final turn in turns) turn.animation];
      expect(
        animations.any(
          (a) => a.flights.any((flight) => flight.path == FlightPath.hop),
        ),
        isTrue,
      );
      expect(
        animations.any(
          (a) => a.flights.any((flight) => flight.path == FlightPath.rise),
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
