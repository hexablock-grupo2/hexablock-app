/// Output port to a device's audio player. Layer 4 implements it over an
/// audio plugin; this layer never imports one.
///
/// A sound is named by an id, not by a file: the implementation knows where
/// each id lives.
abstract interface class ISoundPlayer {
  /// Plays [sound] once. Playing again before it ends is allowed.
  Future<void> play(String sound);

  /// Plays [sound] again and again until [stop].
  Future<void> loop(String sound);

  /// Stops whatever is playing.
  Future<void> stop();

  /// Sets the volume of what plays now and of what plays next, from 0
  /// (silence) to 1 (the player's loudest).
  Future<void> setVolume(double volume);
}
