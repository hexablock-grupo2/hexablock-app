import 'package:meta/meta.dart';

/// Command: mute or unmute the music. The sound effects are not affected.
@immutable
final class SetMusicMuted {
  const SetMusicMuted(this.muted);

  /// `true` to mute, `false` to unmute.
  final bool muted;
}
