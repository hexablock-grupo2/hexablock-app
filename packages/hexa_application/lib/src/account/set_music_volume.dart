import 'package:meta/meta.dart';

/// Command: set the volume of the music.
@immutable
final class SetMusicVolume {
  const SetMusicVolume(this.volume);

  /// The new volume, from 0 to 100. A value outside that range is kept
  /// within it.
  final int volume;
}
