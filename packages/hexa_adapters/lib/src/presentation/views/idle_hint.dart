import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import 'value_equality.dart';

/// What the screen shows to a player who has not touched the game for a
/// while, as plain data. Each part is optional; [none] shows nothing.
///
/// Every hinted move is one the game accepts: it is read from the gestures
/// the game said it would allow.
@immutable
final class IdleHint {
  const IdleHint({
    this.wiggle = const Optional.empty(),
    this.glow = const [],
    this.swipes = const [],
    this.pulseTurns = false,
  });

  /// No hint: the screen shows nothing.
  static const IdleHint none = IdleHint();

  /// The tray item that shakes, by its place in the tray.
  final Optional<int> wiggle;

  /// The board cells to light up, as axial (q, r).
  final List<(int, int)> glow;

  /// The swipe directions to point at, each 0 to 5 as in `Swipe.sixth`.
  final List<int> swipes;

  /// Whether the buttons that turn a tray item draw attention.
  final bool pulseTurns;

  /// Whether there is nothing to show.
  bool get isNone => this == none;

  @override
  bool operator ==(Object other) =>
      other is IdleHint &&
      other.wiggle == wiggle &&
      sameElements(other.glow, glow) &&
      sameElements(other.swipes, swipes) &&
      other.pulseTurns == pulseTurns;

  @override
  int get hashCode => Object.hash(
    wiggle,
    Object.hashAll(glow),
    Object.hashAll(swipes),
    pulseTurns,
  );
}
