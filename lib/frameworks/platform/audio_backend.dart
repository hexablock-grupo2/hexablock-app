/// What [PluginSoundPlayer] needs from an audio plugin, so the plugin can be
/// swapped for a fake in the tests.
///
/// A file is a path as declared in `pubspec.yaml`, such as
/// `assets/audio/sfx/place.wav`. Every method may throw when the device
/// cannot play.
abstract interface class AudioBackend {
  /// Plays [file] once. Calling it again before it ends plays both at once.
  Future<void> playOnce(String file);

  /// Plays [file] again and again until [stop].
  Future<void> playLooped(String file);

  /// Stops everything this backend is playing.
  Future<void> stop();
}
