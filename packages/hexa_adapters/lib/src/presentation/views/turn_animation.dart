import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import 'cell_view.dart';
import 'value_equality.dart';

/// How a turn is shown, as plain data: what each cell looks like and when,
/// the pieces that travel, the effects on cells, and the sounds.
///
/// Every time counts from the start of the animation. The screen draws the
/// board before the turn with the steps on top and, when [length] is over,
/// the real board. So applying every one of [looks] to the board before must
/// give the board after.
///
/// A tile 2 slides from (0, 0) onto the 2 at (2, 0) and they become a 4:
///
/// ```dart
/// const TurnAnimation(
///   length: Duration(milliseconds: 370),
///   flights: [
///     Flight(
///       look: CellView(q: 0, r: 0, label: Optional.of('2')),
///       toQ: 2,
///       toR: 0,
///       path: FlightPath.slide,
///       start: Duration.zero,
///       length: Duration(milliseconds: 180),
///     ),
///   ],
///   looks: [
///     // The 2 is in the air, so its cell is empty.
///     LookChange(at: Duration.zero, look: CellView(q: 0, r: 0)),
///     LookChange(
///       at: Duration(milliseconds: 180),
///       look: CellView(q: 2, r: 0, label: Optional.of('4')),
///     ),
///   ],
///   effects: [
///     CellEffect(
///       q: 2,
///       r: 0,
///       motion: CellMotion.bump,
///       start: Duration(milliseconds: 180),
///       length: Duration(milliseconds: 190),
///       burst: true,
///     ),
///   ],
///   cues: [
///     SoundCue(
///       at: Duration(milliseconds: 180),
///       sound: 'step-4',
///       buzz: Buzz.light,
///     ),
///   ],
///   pointsAt: Optional.of(
///     PointsSpot(at: Duration(milliseconds: 180), q: 2, r: 0),
///   ),
/// )
/// ```
///
/// The lists are not copied, so whoever builds the animation must not change
/// them afterwards.
@immutable
final class TurnAnimation {
  const TurnAnimation({
    required this.length,
    this.looks = const [],
    this.flights = const [],
    this.effects = const [],
    this.cues = const [],
    this.pointsAt = const Optional.empty(),
  });

  /// Nothing to show: the new board appears at once.
  static const TurnAnimation none = TurnAnimation(length: Duration.zero);

  /// When the last step ends. Only a burst or the "+N" may outlast it.
  final Duration length;

  /// The changes of the cells. Those of one cell go in time order; those of
  /// different cells may be mixed.
  final List<LookChange> looks;

  /// What travels over the board, the last one on top.
  final List<Flight> flights;

  final List<CellEffect> effects;

  /// The sounds, in any order.
  final List<SoundCue> cues;

  /// Where the points of the turn appear, or empty to show none on the
  /// board.
  final Optional<PointsSpot> pointsAt;

  @override
  bool operator ==(Object other) =>
      other is TurnAnimation &&
      other.length == length &&
      sameElements(other.looks, looks) &&
      sameElements(other.flights, flights) &&
      sameElements(other.effects, effects) &&
      sameElements(other.cues, cues) &&
      other.pointsAt == pointsAt;

  @override
  int get hashCode => Object.hash(
    length,
    Object.hashAll(looks),
    Object.hashAll(flights),
    Object.hashAll(effects),
    Object.hashAll(cues),
    pointsAt,
  );
}

/// From [at] on, the cell at the coordinates of [look] is drawn as [look].
@immutable
final class LookChange {
  const LookChange({required this.at, required this.look});

  final Duration at;

  /// The whole cell. One with only its coordinates empties the cell.
  final CellView look;

  @override
  bool operator ==(Object other) =>
      other is LookChange && other.at == at && other.look == look;

  @override
  int get hashCode => Object.hash(at, look);
}

/// A piece that travels over the board, such as a tile or a chip.
///
/// It is drawn only while it travels. The [LookChange]s empty the cell it
/// leaves and fill the one it lands on.
@immutable
final class Flight {
  const Flight({
    required this.look,
    required this.toQ,
    required this.toR,
    required this.path,
    required this.start,
    required this.length,
    this.fromLayer = 0,
    this.toLayer = 0,
  });

  /// What travels. Its coordinates are the cell it leaves.
  final CellView look;

  /// The cell it lands on.
  final int toQ;
  final int toR;

  final FlightPath path;
  final Duration start;
  final Duration length;

  /// How many chips are under it when it leaves and when it lands. Both are
  /// 0 in a game without piles.
  final int fromLayer;
  final int toLayer;

  @override
  bool operator ==(Object other) =>
      other is Flight &&
      other.look == look &&
      other.toQ == toQ &&
      other.toR == toR &&
      other.path == path &&
      other.start == start &&
      other.length == length &&
      other.fromLayer == fromLayer &&
      other.toLayer == toLayer;

  @override
  int get hashCode =>
      Object.hash(look, toQ, toR, path, start, length, fromLayer, toLayer);
}

/// How a [Flight] moves. Heights are in hexagon sizes.
enum FlightPath {
  /// In a straight line, slow at both ends.
  slide,

  /// In an arc 0.9 high.
  hop,

  /// Straight up by 2.4, shrinking and fading. It lands nowhere, so it ends
  /// at the cell it leaves.
  rise,
}

/// Something a cell does where it is, over the look it has at that moment.
@immutable
final class CellEffect {
  const CellEffect({
    required this.q,
    required this.r,
    required this.motion,
    required this.start,
    required this.length,
    this.burst = false,
  });

  final int q;
  final int r;
  final CellMotion motion;
  final Duration start;
  final Duration length;

  /// Whether small pieces of the cell's colour fly out when it starts.
  final bool burst;

  @override
  bool operator ==(Object other) =>
      other is CellEffect &&
      other.q == q &&
      other.r == r &&
      other.motion == motion &&
      other.start == start &&
      other.length == length &&
      other.burst == burst;

  @override
  int get hashCode => Object.hash(q, r, motion, start, length, burst);
}

/// What a [CellEffect] does to a cell. Sizes are times the normal one.
enum CellMotion {
  /// Falls into place: from 1.2 to 1, and from a little above.
  drop,

  /// Gets smaller and back, by 0.1: the blow of a piece that lands.
  squash,

  /// Turns white little by little.
  flash,

  /// Still white, swells to 1.25 and shrinks to nothing.
  pop,

  /// Swells by 0.28 and back, from white to its colour: two cells joined.
  bump,

  /// Swells by 0.08 and back, from white to its colour: a piece fits.
  snap,

  /// Grows from nothing, a little too much, and settles.
  appear,
}

/// A sound, with the buzz that goes with it, at one moment.
@immutable
final class SoundCue {
  const SoundCue({
    required this.at,
    required this.sound,
    this.buzz = Buzz.none,
  });

  final Duration at;

  /// The sound id, one of those the mapper lists.
  final String sound;

  final Buzz buzz;

  @override
  bool operator ==(Object other) =>
      other is SoundCue &&
      other.at == at &&
      other.sound == sound &&
      other.buzz == buzz;

  @override
  int get hashCode => Object.hash(at, sound, buzz);
}

/// How strongly the phone buzzes.
enum Buzz { none, light, medium, heavy }

/// Where and when the points of the turn appear.
@immutable
final class PointsSpot {
  const PointsSpot({required this.at, required this.q, required this.r});

  final Duration at;
  final int q;
  final int r;

  @override
  bool operator ==(Object other) =>
      other is PointsSpot && other.at == at && other.q == q && other.r == r;

  @override
  int get hashCode => Object.hash(at, q, r);
}
