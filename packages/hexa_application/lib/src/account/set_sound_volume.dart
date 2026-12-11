import 'package:meta/meta.dart';

/// Command: set the volume of the sound effects.
@immutable
final class SetSoundVolume {
  const SetSoundVolume(this.volume);

  /// The new volume, from 0 to 100. A value outside that range is kept
  /// within it.
  final int volume;
}
