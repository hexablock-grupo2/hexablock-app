import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_adapters/src/variants/fit/fit_cell_view_mapper.dart';
import 'package:hexa_adapters/src/variants/fit/fit_turn_animations.dart';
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

const _board = BoardViewMapper<PieceId>(FitCellViewMapper());
const _animations = FitTurnAnimations(_board);

final _at = DateTime.utc(2026, 12, 10);

/// The turn of a real game after the moves before it, with the events the
/// rules raise, and how it is shown.
typedef _Turn = ({
  FitState before,
  List<GameEvent> events,
  FitState after,
  TurnAnimation animation,
});

_Turn _play(List<FitMove> earlier, FitMove move) {
  final session = fitFixture().newGame(1, _at);
  for (final each in earlier) {
    if (!session.play(each, _at).isSuccess) {
      throw StateError('The earlier move was refused: $each');
    }
  }
  final before = session.current().state;
  final turn = switch (session.play(move, _at)) {
    Success(:final value) => value,
    Failure(:final error) => throw StateError('Not played: $error'),
  };
  final after = turn.snapshot.state;
  return (
    before: before,
    events: turn.events,
    after: after,
    animation: _animations.toAnimation(before, turn.events, after),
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

const _single = PieceId(4);
const _place = PlaceFitPiece(_single, HexCoord(0, 0));

_Turn _placing() => _play(const [], _place);

_Turn _takingOut() => _play(const [_place], const RemoveFitPiece(_single));

_Turn _turning() =>
    _play(const [], const RotateFitPiece(_single, RotationDirection.clockwise));

void main() {
  group('FitTurnAnimations', () {
    test('should_drop_and_snap_the_piece_in_when_it_is_placed', () {
      // Arrange
      final turn = _placing();

      // Act
      final animation = turn.animation;

      // Assert
      expect(animation.looks.single.at, Duration.zero);
      expect(animation.looks.single.look.color, const Optional.of('piece-4'));
      expect(
        [for (final effect in animation.effects) effect.motion],
        [CellMotion.drop, CellMotion.snap],
      );
      expect(animation.effects.last.start, const Duration(milliseconds: 120));
      expect(animation.cues, [
        const SoundCue(
          at: Duration(milliseconds: 105),
          sound: 'fit-place',
          buzz: Buzz.medium,
        ),
      ]);
      expect(animation.length, const Duration(milliseconds: 280));
      expect(_problems(turn), isEmpty);
    });

    test('should_show_no_points_when_the_game_goes_on', () {
      // Arrange
      final turn = _placing();

      // Act
      final spot = turn.animation.pointsAt;

      // Assert
      expect(spot, const Optional<PointsSpot>.empty());
    });

    test('should_show_the_points_on_the_piece_when_the_game_is_won', () {
      // Arrange
      final turn = _placing();

      // Act
      final animation = _animations.toAnimation(turn.before, [
        ...turn.events,
        const GameOver(GameOutcome.victory),
      ], turn.after);

      // Assert
      expect(
        animation.pointsAt,
        const Optional.of(
          PointsSpot(at: Duration(milliseconds: 200), q: 0, r: 0),
        ),
      );
    });

    test('should_rise_and_fade_the_piece_when_it_is_taken_off', () {
      // Arrange
      final turn = _takingOut();

      // Act
      final animation = turn.animation;

      // Assert
      final flight = animation.flights.single;
      expect(flight.path, FlightPath.rise);
      expect((flight.look.q, flight.look.r), (0, 0));
      expect(flight.look.color, const Optional.of('piece-4'));
      expect(flight.length, const Duration(milliseconds: 240));
      expect(animation.looks.single.at, Duration.zero);
      expect(animation.looks.single.look.color, const Optional<String>.empty());
      expect(animation.cues, [
        const SoundCue(
          at: Duration.zero,
          sound: 'fit-remove',
          buzz: Buzz.light,
        ),
      ]);
      expect(_problems(turn), isEmpty);
    });

    test('should_only_make_the_turn_sound_when_a_piece_is_turned', () {
      // Arrange
      final turn = _turning();

      // Act
      final animation = turn.animation;

      // Assert
      expect(animation.cues, [
        const SoundCue(at: Duration.zero, sound: 'turn'),
      ]);
      expect(animation.looks, isEmpty);
      expect(animation.flights, isEmpty);
      expect(animation.effects, isEmpty);
      expect(animation.length, Duration.zero);
      expect(_problems(turn), isEmpty);
    });

    test('should_show_nothing_when_the_events_are_unknown', () {
      // Arrange
      final turn = _placing();

      // Act
      final animation = _animations.toAnimation(turn.before, const [
        _UnknownEvent(),
      ], turn.after);

      // Assert
      expect(animation, TurnAnimation.none);
    });

    test('should_not_throw_when_the_piece_is_not_on_the_board', () {
      // Arrange
      final turn = _placing();

      // Act
      final animation = _animations.toAnimation(turn.before, const [
        FitPieceRemoved(PieceId(3)),
        FitPiecePlaced(PieceId(3)),
      ], turn.before);

      // Assert
      expect(animation, TurnAnimation.none);
    });

    test('should_list_the_sounds_its_cues_play_when_asked', () {
      // Arrange
      final turns = [_placing(), _takingOut(), _turning()];

      // Act
      final heard = {
        for (final turn in turns)
          for (final cue in turn.animation.cues) cue.sound,
      };

      // Assert
      expect(_animations.sounds(), heard);
    });
  });

  group('FitTurnAnimations over a whole game', () {
    test('should_end_on_the_real_board_when_two_hundred_turns_are_played', () {
      // Arrange
      final turns = animatedTurns(
        fitFixture(),
        cells: const FitCellViewMapper(),
        animations: _animations,
      );

      // Act
      final problems = problemsIn(turns, sounds: _animations.sounds());

      // Assert: it also saw a placing, a taking out and a turn, or it could
      // pass empty
      final animations = [for (final turn in turns) turn.animation];
      expect(turns, hasLength(200));
      expect(
        eventNamesOf(turns),
        containsAll(const {
          'fit-piece-placed',
          'fit-piece-removed',
          'fit-piece-turned',
        }),
      );
      for (final sound in const ['fit-place', 'fit-remove', 'turn']) {
        expect(
          animations.any((a) => a.cues.any((cue) => cue.sound == sound)),
          isTrue,
          reason: sound,
        );
      }
      expect(
        animations.any(
          (a) => a.flights.any((flight) => flight.path == FlightPath.rise),
        ),
        isTrue,
      );
      expect(problems, isEmpty);
    });
  });
}
