import 'package:meta/meta.dart';

/// Command: mute or unmute the sound effects. The music is not affected.
@immutable
final class SetSoundMuted {
  const SetSoundMuted(this.muted);

  /// `true` to mute, `false` to unmute.
  final bool muted;
}
