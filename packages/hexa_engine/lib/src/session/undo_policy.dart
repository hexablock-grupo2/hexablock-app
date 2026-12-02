/// How much a variant lets the player undo (Strategy): how many moves back,
/// and how many times per game. Hexa Fit without limit, Hexa Merge one move,
/// once per game.
abstract class UndoPolicy {
  const UndoPolicy();

  /// Whether the history may keep [moves] moves that can be undone. The
  /// history forgets the oldest ones until this is `true`.
  bool canKeep(int moves);

  /// Whether the player may undo once more, after undoing [undosUsed] times
  /// in this game.
  bool canUndoAgain(int undosUsed);
}
