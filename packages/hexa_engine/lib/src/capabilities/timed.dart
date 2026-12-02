/// A game with a stopwatch (Hexa Fit, for its stars). An optional
/// capability, like `IUndoable`.
abstract interface class ITimed {
  /// The time played until [at]. Paused time does not count.
  Duration elapsed(DateTime at);
}
