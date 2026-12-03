import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// The player's settings on this device.
@immutable
final class UserSettings {
  const UserSettings({
    required this.language,
    required this.soundMuted,
    required this.musicMuted,
  });

  /// The settings before the player changes anything: the device's
  /// language, with sound effects and music on.
  const UserSettings.defaults()
    : language = const Optional.empty(),
      soundMuted = false,
      musicMuted = false;

  /// The language the player chose, as a code such as `es`, or empty to
  /// follow the device.
  final Optional<String> language;

  /// Whether the sound effects are off.
  final bool soundMuted;

  /// Whether the music is off.
  final bool musicMuted;

  /// A copy with [language] instead.
  UserSettings withLanguage(Optional<String> language) => UserSettings(
    language: language,
    soundMuted: soundMuted,
    musicMuted: musicMuted,
  );

  /// A copy with the sound effects [muted] or not.
  UserSettings withSoundMuted(bool muted) => UserSettings(
    language: language,
    soundMuted: muted,
    musicMuted: musicMuted,
  );

  /// A copy with the music [muted] or not.
  UserSettings withMusicMuted(bool muted) => UserSettings(
    language: language,
    soundMuted: soundMuted,
    musicMuted: muted,
  );

  @override
  bool operator ==(Object other) =>
      other is UserSettings &&
      other.language == language &&
      other.soundMuted == soundMuted &&
      other.musicMuted == musicMuted;

  @override
  int get hashCode => Object.hash(language, soundMuted, musicMuted);

  @override
  String toString() =>
      'UserSettings($language, sound muted: $soundMuted, '
      'music muted: $musicMuted)';
}
