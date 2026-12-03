import 'package:meta/meta.dart';

/// Command: play [move] in the active game.
@immutable
final class ApplyMove<TMove> {
  const ApplyMove(this.move);

  /// The variant's move, already built by the screen from the gesture.
  final TMove move;
}
