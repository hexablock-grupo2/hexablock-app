import 'package:hexa_common/hexa_common.dart';

/// What [PluginSoundPlayer] needs from an audio plugin, so the plugin can be
/// swapped for a fake in the tests.
///
/// A file is a path as declared in `pubspec.yaml`, such as
/// `assets/audio/sfx/place.wav`. Every method may throw when the device
/// cannot play.
abstract interface class AudioBackend {
  /// Loads [files] for [playOnce] without playing them, and lets go of every
  /// other loaded one: a phone limits how many an app may keep. Skips a file
  /// that cannot be loaded.
  Future<void> prepare(List<String> files);

  /// Plays [file] once. Calling it again before it ends plays both at once.
  Future<void> playOnce(String file);

  /// Plays [file] again and again until [stop].
  Future<void> playLooped(String file);

  /// Stops everything this backend is playing.
  Future<void> stop();

  /// Holds the loop where it is, for an app that is hidden. Does nothing
  /// when no loop is playing.
  Future<void> pause();

  /// Continues the loop that [pause] held. Does nothing when [pause] held
  /// none, or when [stop] came after it.
  Future<void> resume();

  /// Sets the volume, from 0 to 1, of the loop that plays and of everything
  /// this backend plays next.
  Future<void> setVolume(double volume);
}

/// An [AudioBackend] made for one loop, as [SeamlessMusic] needs it.
abstract interface class LoopBackend implements AudioBackend {
  /// How far the loop is, or nothing when the device does not know.
  Future<Optional<LoopProgress>> progress();

  /// Stops everything and frees the player of the loop. The backend is not
  /// used again.
  Future<void> dispose();
}

/// How long a loop lasts and where it is now.
final class LoopProgress {
  const LoopProgress({required this.length, required this.position});

  final Duration length;
  final Duration position;

  /// How long until the loop starts again.
  Duration get left => length - position;
}
