/// Output port that turns the game's sound effects and music on and off,
/// sets their volumes and chooses the music track.
///
/// None of them can fail in a way the player must know about, so they
/// return no `Result`.
abstract interface class IAudioControl {
  /// Mutes or unmutes the sound effects.
  Future<void> setSoundMuted(bool muted);

  /// Mutes or unmutes the music.
  Future<void> setMusicMuted(bool muted);

  /// Sets the volume of the sound effects, from 0 to 100.
  Future<void> setSoundVolume(int volume);

  /// Sets the volume of the music, from 0 to 100.
  Future<void> setMusicVolume(int volume);

  /// Switches the music to the track with this id.
  Future<void> chooseMusic(String track);
}
