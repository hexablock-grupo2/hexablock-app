import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/merge/merge_cell_view_mapper.dart';
import 'package:hexa_adapters/src/variants/merge/merge_turn_animations.dart';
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

const _board = BoardViewMapper<NumberTile>(MergeCellViewMapper());
const _animations = MergeTurnAnimations(_board);

MergeState _state(Map<HexCoord, int> tiles) {
  var board = HexBoard<NumberTile>.empty(HexagonShape(1));
  tiles.forEach((at, value) => board = board.put(at, NumberTile(value)));
  return MergeState(board);
}

/// One slide of the real slider, with the events the rules raise, and how it
/// is shown. A new tile appears at [spawn] when it is given.
typedef _Turn = ({
  MergeState before,
  List<GameEvent> events,
  MergeState after,
  TurnAnimation animation,
});

_Turn _slide(
  Map<HexCoord, int> tiles,
  HexDirection direction, {
  List<HexCoord> spawn = const [],
}) {
  final before = _state(tiles);
  final outcome = const MergeSlider<NumberTile>().slide(
    before.board(),
    direction,
  );
  var board = outcome.board;
  for (final at in spawn) {
    board = board.put(at, NumberTile(2));
  }
  final events = <GameEvent>[
    TilesSlid(outcome.moves),
    for (final merge in outcome.merges) TileMerged(merge.at, merge.cell.value),
    for (final at in spawn) TileSpawned(at, 2),
  ];
  final after = MergeState(board);
  return (
    before: before,
    events: events,
    after: after,
    animation: _animations.toAnimation(before, events, after),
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

/// A lone 2 slides east to the edge.
_Turn _plainSlide() => _slide({const HexCoord(-1, 0): 2}, HexDirection.east);

/// Two pairs join in the same slide, on two lines.
_Turn _twoJoins() => _slide(
  {
    const HexCoord(-1, 0): 2,
    const HexCoord(0, 0): 2,
    const HexCoord(-1, 1): 4,
    const HexCoord(0, 1): 4,
  },
  HexDirection.east,
  spawn: const [HexCoord(0, -1)],
);

void main() {
  group('MergeTurnAnimations', () {
    test('should_slide_every_tile_when_the_board_slides', () {
      // Arrange
      final turn = _plainSlide();

      // Act
      final animation = turn.animation;

      // Assert
      expect(animation.flights, hasLength(1));
      final flight = animation.flights.single;
      expect(flight.path, FlightPath.slide);
      expect((flight.look.q, flight.look.r), (-1, 0));
      expect(flight.look.label, const Optional.of('2'));
      expect((flight.toQ, flight.toR), (1, 0));
      expect(flight.start, Duration.zero);
      expect(flight.length, const Duration(milliseconds: 180));
      expect(animation.length, const Duration(milliseconds: 180));
    });

    test('should_leave_the_cell_empty_when_its_tile_is_in_the_air', () {
      // Arrange
      final turn = _slide({
        const HexCoord(-1, 0): 2,
        const HexCoord(-1, 1): 4,
      }, HexDirection.east);

      // Act
      final looks = [
        for (final change in turn.animation.looks)
          (change.at.inMilliseconds, change.look.q, change.look.r),
      ];

      // Assert: both leave at the start and land when the slide ends
      expect(looks, [(0, -1, 0), (0, -1, 1), (180, 1, 0), (180, 0, 1)]);
    });

    test('should_show_the_join_after_the_slide_when_two_tiles_meet', () {
      // Arrange
      final turn = _slide({
        const HexCoord(-1, 0): 2,
        const HexCoord(0, 0): 2,
      }, HexDirection.east);

      // Act
      final animation = turn.animation;

      // Assert
      expect(animation.flights, hasLength(2));
      expect(animation.looks.last.at, const Duration(milliseconds: 180));
      expect(animation.looks.last.look.label, const Optional.of('4'));
      expect(animation.effects.single.motion, CellMotion.bump);
      expect(animation.effects.single.burst, isTrue);
      expect(animation.effects.single.start, const Duration(milliseconds: 180));
      expect(animation.cues.single.sound, 'step-4');
      expect(animation.cues.single.buzz, Buzz.light);
      expect(_problems(turn), isEmpty);
    });

    test('should_join_each_pair_a_little_sooner_when_several_meet', () {
      // Arrange
      final turn = _twoJoins();

      // Act
      final joins = [
        for (final effect in turn.animation.effects)
          if (effect.motion == CellMotion.bump) effect,
      ];
      final steps = [
        for (final cue in turn.animation.cues)
          if (cue.sound.startsWith('step')) cue.sound,
      ];

      // Assert
      expect(joins, hasLength(2));
      expect(joins[0].start, const Duration(milliseconds: 180));
      expect(joins[1].start, const Duration(microseconds: 256500));
      expect(steps, ['step-4', 'step-5']);
    });

    test('should_keep_the_tile_in_place_when_it_waits_for_its_join', () {
      // Arrange
      final turn = _twoJoins();
      final waiting = turn.animation.looks.where(
        (change) => change.look.q == 0 && change.look.r == 1,
      );

      // Act
      final shown = [
        for (final change in waiting)
          (change.at.inMicroseconds, change.look.label),
      ];

      // Assert: the 4 lands, then the 8 appears at the second join
      expect(shown, [
        (180000, const Optional.of('4')),
        (256500, const Optional.of('8')),
      ]);
    });

    test('should_show_the_new_tile_last_when_one_appears', () {
      // Arrange
      final turn = _twoJoins();

      // Act
      final animation = turn.animation;
      final appear = animation.effects.singleWhere(
        (effect) => effect.motion == CellMotion.appear,
      );
      final lastJoin = animation.effects
          .where((effect) => effect.motion == CellMotion.bump)
          .map((effect) => effect.start + effect.length)
          .reduce((a, b) => a > b ? a : b);

      // Assert
      expect((appear.q, appear.r), (0, -1));
      expect(appear.start, lastJoin + const Duration(milliseconds: 60));
      expect(appear.length, const Duration(milliseconds: 170));
      expect(animation.length, appear.start + appear.length);
      expect(animation.cues.last.sound, 'spawn');
      expect(animation.cues.last.at, appear.start);
    });

    test('should_show_the_points_where_the_last_pair_joins', () {
      // Arrange
      final turn = _twoJoins();

      // Act
      final spot = turn.animation.pointsAt;

      // Assert
      expect(
        spot,
        const Optional.of(
          PointsSpot(at: Duration(microseconds: 256500), q: 0, r: 1),
        ),
      );
    });

    test('should_show_no_points_when_nothing_joins', () {
      // Arrange
      final turn = _plainSlide();

      // Act
      final spot = turn.animation.pointsAt;

      // Assert
      expect(spot, const Optional<PointsSpot>.empty());
    });

    test('should_end_on_the_real_board_when_every_step_is_applied', () {
      // Arrange
      final turns = [_plainSlide(), _twoJoins()];

      // Act
      final problems = [for (final turn in turns) ..._problems(turn)];

      // Assert
      expect(problems, isEmpty);
    });

    test('should_show_nothing_when_the_events_are_unknown', () {
      // Arrange
      final state = _state({const HexCoord(0, 0): 2});

      // Act
      final animation = _animations.toAnimation(state, const [
        _UnknownEvent(),
      ], state);

      // Assert
      expect(animation, TurnAnimation.none);
    });

    test('should_not_throw_when_a_slide_names_a_cell_with_no_tile', () {
      // Arrange
      final state = _state({const HexCoord(0, 0): 2});
      final events = <GameEvent>[
        TilesSlid(const [CellSlide(HexCoord(1, 0), HexCoord(-1, 0))]),
      ];

      // Act
      final animation = _animations.toAnimation(state, events, state);

      // Assert
      expect(animation.flights, isEmpty);
    });

    test('should_list_the_sounds_its_cues_play_when_asked', () {
      // Arrange
      final heard = {for (final cue in _twoJoins().animation.cues) cue.sound};

      // Act
      final listed = _animations.sounds();

      // Assert
      expect(listed, containsAll(heard));
      expect(listed, hasLength(6));
    });
  });

  group('MergeTurnAnimations over a whole game', () {
    test('should_end_on_the_real_board_when_two_hundred_turns_are_played', () {
      // Arrange
      final turns = animatedTurns(
        mergeFixture(),
        cells: const MergeCellViewMapper(),
        animations: _animations,
      );

      // Act
      final problems = problemsIn(turns, sounds: _animations.sounds());

      // Assert: it also saw a slide, a join and a new tile, or it could pass
      // empty
      final animations = [for (final turn in turns) turn.animation];
      expect(turns, hasLength(200));
      expect(
        eventNamesOf(turns),
        containsAll(const {'tiles-slid', 'tile-merged', 'tile-spawned'}),
      );
      expect(animations.any((a) => a.flights.isNotEmpty), isTrue);
      expect(
        animations.any(
          (a) => a.effects.any((effect) => effect.motion == CellMotion.bump),
        ),
        isTrue,
      );
      expect(
        animations.any((a) => a.cues.any((cue) => cue.sound == 'spawn')),
        isTrue,
      );
      expect(problems, isEmpty);
    });
  });
}
