import '../shared/game_outcome.dart';
import 'game_event.dart';

/// The game ended with a victory or a defeat. Shared by every variant.
final class GameOver extends GameEvent {
  const GameOver(this.outcome);

  final GameOutcome outcome;

  @override
  String name() => 'game-over';
}
