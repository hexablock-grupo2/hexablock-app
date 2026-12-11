import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:meta/meta.dart';

import '../shared/json_map.dart';
import '../shared/json_support.dart';
import '../storage/json_reading.dart';
import '../storage/key_value_store.dart';

/// Keeps the player's settings on the device (Repository).
final class LocalSettingsRepository implements ISettingsRepository {
  LocalSettingsRepository(this._store);

  static const String _key = 'settings';

  final IKeyValueStore _store;

  /// Settings that cannot be read are taken as the defaults, unlike the
  /// progress or a game: the player can choose them again, and nothing else
  /// should stop working because of them.
  @override
  @useResult
  Future<Result<UserSettings, AppError>> load() async =>
      Success(switch (await readSavedJson(_store, _key)) {
        Success(value: Present(value: final json)) => _read(json),
        _ => const UserSettings.defaults(),
      });

  @override
  @useResult
  Future<Result<void, AppError>> save(UserSettings settings) => _store.write(
    _key,
    jsonEncode({
      if (settings.language case Present(value: final code)) 'language': code,
      'soundMuted': settings.soundMuted,
      'musicMuted': settings.musicMuted,
      'soundVolume': settings.soundVolume,
      'musicVolume': settings.musicVolume,
      'musicTrack': settings.musicTrack,
      'theme': settings.theme,
    }),
  );

  /// The mutes are required. The volumes, the track and the theme are not,
  /// because a file saved by an older version has none: a missing or
  /// unreadable one is replaced by its default and never loses the mutes or
  /// the language.
  static UserSettings _read(JsonMap json) => switch (json) {
    {'soundMuted': final bool sound, 'musicMuted': final bool music} =>
      UserSettings(
            language: readOptionalField(json, 'language'),
            soundMuted: sound,
            musicMuted: music,
          )
          .withSoundVolume(
            _readVolume(json, 'soundVolume', UserSettings.defaultSoundVolume),
          )
          .withMusicVolume(
            _readVolume(json, 'musicVolume', UserSettings.defaultMusicVolume),
          )
          .withMusicTrack(
            _readId(json, 'musicTrack', UserSettings.defaultMusicTrack),
          )
          .withTheme(_readId(json, 'theme', UserSettings.defaultTheme)),
    _ => const UserSettings.defaults(),
  };

  static int _readVolume(JsonMap json, String key, int fallback) =>
      switch (json[key]) {
        final num volume => volume.round(),
        _ => fallback,
      };

  static String _readId(JsonMap json, String key, String fallback) =>
      switch (json[key]) {
        final String id when id.isNotEmpty => id,
        _ => fallback,
      };
}
