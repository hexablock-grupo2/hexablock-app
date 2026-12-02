import 'undo_policy.dart';

/// Only the last [moves] moves can be undone, and only [uses] times per game
/// (Hexa Merge: one move, once per game).
final class LimitedUndo extends UndoPolicy {
  /// Throws [ArgumentError] when [moves] or [uses] is below 1.
  LimitedUndo({required this.moves, required this.uses}) {
    if (moves < 1) {
      throw ArgumentError.value(moves, 'moves', 'must be at least 1');
    }
    if (uses < 1) {
      throw ArgumentError.value(uses, 'uses', 'must be at least 1');
    }
  }

  final int moves;
  final int uses;

  @override
  bool canKeep(int moves) => moves <= this.moves;

  @override
  bool canUndoAgain(int undosUsed) => undosUsed < uses;
}
