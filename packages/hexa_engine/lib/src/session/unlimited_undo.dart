import 'undo_policy.dart';

/// Every move can be undone, as many times as the player wants (Hexa Fit).
final class UnlimitedUndo extends UndoPolicy {
  const UnlimitedUndo();

  @override
  bool canKeep(int moves) => true;

  @override
  bool canUndoAgain(int undosUsed) => true;
}
