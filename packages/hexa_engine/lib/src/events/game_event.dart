/// Something that happened during a turn, such as a cleared line or a
/// merged tile. Listeners (Observer pattern) react to it, for example by
/// playing a sound.
abstract class GameEvent {
  const GameEvent();

  /// A neutral name for the event (for example `line-cleared`). The audio
  /// listener looks it up in a table, so a new variant adds rows to the table
  /// instead of editing the listener.
  String name();
}
