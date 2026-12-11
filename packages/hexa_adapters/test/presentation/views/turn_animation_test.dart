import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../../support/fake_game.dart';

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

/// An animation with one step of each kind, built from new objects on every
/// call, so equal animations never share a step.
TurnAnimation _animation({
  int toQ = 2,
  CellMotion motion = CellMotion.bump,
  String sound = 'step-4',
  String label = '4',
  int pointsQ = 2,
}) => TurnAnimation(
  length: _ms(370),
  looks: [
    LookChange(
      at: _ms(180),
      look: CellView(q: 2, r: 0, label: Optional.of(label)),
    ),
  ],
  flights: [
    Flight(
      look: const CellView(q: 0, r: 0, label: Optional.of('2')),
      toQ: toQ,
      toR: 0,
      path: FlightPath.slide,
      start: _ms(0),
      length: _ms(180),
    ),
  ],
  effects: [
    CellEffect(
      q: 2,
      r: 0,
      motion: motion,
      start: _ms(180),
      length: _ms(190),
      burst: true,
    ),
  ],
  cues: [SoundCue(at: _ms(180), sound: sound, buzz: Buzz.light)],
  pointsAt: Optional.of(PointsSpot(at: _ms(180), q: pointsQ, r: 0)),
);

void main() {
  group('TurnAnimation', () {
    test('should_be_equal_when_every_step_is_the_same', () {
      // Arrange
      final first = _animation();
      final second = _animation();

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
    });

    test('should_differ_when_one_step_is_different', () {
      // Arrange
      final animation = _animation();
      final others = [
        _animation(toQ: 1),
        _animation(motion: CellMotion.squash),
        _animation(sound: 'step-5'),
        _animation(label: '8'),
        _animation(pointsQ: 1),
      ];

      // Act
      final equal = [for (final other in others) other == animation];

      // Assert
      expect(equal, everyElement(isFalse));
    });
  });

  group('NoTurnAnimations', () {
    test('should_show_nothing_when_a_turn_is_played', () {
      // Arrange
      const mapper = NoTurnAnimations<FakeState>();

      // Act
      final animation = mapper.toAnimation(FakeState(), const [
        GameOver(GameOutcome.victory),
      ], FakeState());

      // Assert
      expect(animation, TurnAnimation.none);
      expect(mapper.sounds(), isEmpty);
    });
  });
}
