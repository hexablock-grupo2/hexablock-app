import 'package:hexa_common/hexa_common.dart';

import '../../presentation/views/turn_animation.dart';

/// The sound of the [index]-th step of a chain, counting from 0: a ladder
/// from `step-1` to `step-8` that stays on its last step.
String stepSound(int index) => 'step-${index < 7 ? index + 1 : 8}';

/// Every sound [stepSound] can answer.
const Set<String> stepSounds = {
  'step-1',
  'step-2',
  'step-3',
  'step-4',
  'step-5',
  'step-6',
  'step-7',
  'step-8',
};

/// [milliseconds] as a duration, to the microsecond.
Duration millis(double milliseconds) =>
    Duration(microseconds: (milliseconds * 1000).round());

/// The animation of the steps given: it ends when the last one does.
TurnAnimation animationOf({
  required List<LookChange> looks,
  required List<Flight> flights,
  required List<CellEffect> effects,
  required List<SoundCue> cues,
  required Optional<PointsSpot> pointsAt,
}) {
  var end = Duration.zero;
  void reach(Duration time) {
    if (time > end) {
      end = time;
    }
  }

  for (final look in looks) {
    reach(look.at);
  }
  for (final flight in flights) {
    reach(flight.start + flight.length);
  }
  for (final effect in effects) {
    reach(effect.start + effect.length);
  }
  for (final cue in cues) {
    reach(cue.at);
  }
  if (pointsAt case Present(value: final spot)) {
    reach(spot.at);
  }
  return TurnAnimation(
    length: end,
    looks: looks,
    flights: flights,
    effects: effects,
    cues: cues,
    pointsAt: pointsAt,
  );
}
