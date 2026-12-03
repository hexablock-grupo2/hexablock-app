/// Output port that turns the game's sound effects and music on and off,
/// each one on its own.
///
/// Neither can fail in a way the player must know about, so they return no
/// `Result`.
abstract interface class IAudioControl {
  /// Mutes or unmutes the sound effects.
  Future<void> setSoundMuted(bool muted);

  /// Mutes or unmutes the music.
  Future<void> setMusicMuted(bool muted);
}
