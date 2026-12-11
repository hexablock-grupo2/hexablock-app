import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

/// The player's settings on this device.
@immutable
final class UserSettings {
  const UserSettings({
    required this.language,
    required this.soundMuted,
    required this.musicMuted,
    this.soundVolume = defaultSoundVolume,
    this.musicVolume = defaultMusicVolume,
    this.musicTrack = defaultMusicTrack,
  });

  /// The settings before the player changes anything: the device's
  /// language, with sound effects and music on at their usual volumes.
  const UserSettings.defaults()
    : language = const Optional.empty(),
      soundMuted = false,
      musicMuted = false,
      soundVolume = defaultSoundVolume,
      musicVolume = defaultMusicVolume,
      musicTrack = defaultMusicTrack;

  /// The volume of the sound effects before the player changes it.
  static const int defaultSoundVolume = 100;

  /// The volume of the music before the player changes it.
  static const int defaultMusicVolume = 70;

  /// The music track played before the player chooses another.
  static const String defaultMusicTrack = 'guitar';

  /// The lowest volume.
  static const int minVolume = 0;

  /// The highest volume.
  static const int maxVolume = 100;

  /// The language the player chose, as a code such as `es`, or empty to
  /// follow the device.
  final Optional<String> language;

  /// Whether the sound effects are off.
  final bool soundMuted;

  /// Whether the music is off.
  final bool musicMuted;

  /// The volume of the sound effects, from 0 to 100.
  final int soundVolume;

  /// The volume of the music, from 0 to 100.
  final int musicVolume;

  /// The id of the music track the player chose.
  final String musicTrack;

  /// A copy with [language] instead.
  UserSettings withLanguage(Optional<String> language) =>
      _copy(language: language);

  /// A copy with the sound effects [muted] or not.
  UserSettings withSoundMuted(bool muted) => _copy(soundMuted: muted);

  /// A copy with the music [muted] or not.
  UserSettings withMusicMuted(bool muted) => _copy(musicMuted: muted);

  /// A copy with the sound effects at [volume], kept within 0 to 100.
  UserSettings withSoundVolume(int volume) =>
      _copy(soundVolume: volume.clamp(minVolume, maxVolume));

  /// A copy with the music at [volume], kept within 0 to 100.
  UserSettings withMusicVolume(int volume) =>
      _copy(musicVolume: volume.clamp(minVolume, maxVolume));

  /// A copy with the music [track] instead.
  UserSettings withMusicTrack(String track) => _copy(musicTrack: track);

  UserSettings _copy({
    Optional<String>? language,
    bool? soundMuted,
    bool? musicMuted,
    int? soundVolume,
    int? musicVolume,
    String? musicTrack,
  }) => UserSettings(
    language: language ?? this.language,
    soundMuted: soundMuted ?? this.soundMuted,
    musicMuted: musicMuted ?? this.musicMuted,
    soundVolume: soundVolume ?? this.soundVolume,
    musicVolume: musicVolume ?? this.musicVolume,
    musicTrack: musicTrack ?? this.musicTrack,
  );

  @override
  bool operator ==(Object other) =>
      other is UserSettings &&
      other.language == language &&
      other.soundMuted == soundMuted &&
      other.musicMuted == musicMuted &&
      other.soundVolume == soundVolume &&
      other.musicVolume == musicVolume &&
      other.musicTrack == musicTrack;

  @override
  int get hashCode => Object.hash(
    language,
    soundMuted,
    musicMuted,
    soundVolume,
    musicVolume,
    musicTrack,
  );

  @override
  String toString() =>
      'UserSettings($language, sound muted: $soundMuted, '
      'music muted: $musicMuted, sound volume: $soundVolume, '
      'music volume: $musicVolume, track: $musicTrack)';
}
