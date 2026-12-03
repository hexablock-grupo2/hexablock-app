/// Output port that tells the current time.
///
/// The use cases ask it and pass the time to the domain as data, so the
/// engine never reads the system clock and a test can fix the time. It also
/// gives the seed of a new game.
abstract interface class IClock {
  /// The current time.
  DateTime now();
}
