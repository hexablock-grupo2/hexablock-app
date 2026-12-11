import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexablock_app/frameworks/platform/bundle_asset_reader.dart';
import 'package:hexablock_app/frameworks/platform/music_tracks.dart';
import 'package:hexablock_app/frameworks/platform/plugin_sound_player.dart';
import 'package:hexablock_app/frameworks/presentation/game/end_moment.dart';
import 'package:hexablock_app/frameworks/presentation/game/game_screen.dart';
import 'package:hexablock_app/frameworks/presentation/widgets/alert_layer.dart';

import '../../support/results.dart';

class _NoSubmission implements ILeaderboardSubmission {
  @override
  List<ResultSubmissionDto> resultsOf(PlayerProgress progress) => const [];
}

final _lines = HexaLinesModule(
  submission: _NoSubmission(),
  factories: (_) => throw UnimplementedError(),
);
final _fit = HexaFitModule(
  submission: _NoSubmission(),
  factories: (_) => throw UnimplementedError(),
);
final _sort = HexaSortModule(
  submission: _NoSubmission(),
  factories: (_) => throw UnimplementedError(),
);
final _merge = HexaMergeModule(
  submission: _NoSubmission(),
  factories: (_) => throw UnimplementedError(),
);

/// The sound ids each variant module declares, as the app registers them.
List<Map<String, String>> _declaredSounds() => [
  _lines.sounds(),
  _fit.sounds(),
  _sort.sounds(),
  _merge.sounds(),
];

/// The sound ids the animations of the variant modules may play.
List<Set<String>> _animationSounds() => [
  _lines.animations().sounds(),
  _fit.animations().sounds(),
  _sort.animations().sounds(),
  _merge.animations().sounds(),
];

/// The sound ids the screens play themselves.
const _screenSounds = [
  AlertLayer.warningSound,
  EndMoment.winSound,
  EndMoment.loseSound,
  GameScreen.refusedSound,
  GameScreen.pickedSound,
];

/// Sounds that are bundled before any code plays them: the new moves will.
/// Remove an id from here when its user arrives.
const _notUsedYet = <String>[];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final reader = BundleAssetReader();

  group('bundled sounds', () {
    test('should_find_a_bundled_file_when_a_module_declares_a_sound', () async {
      // Arrange
      final ids = {
        for (final sounds in _declaredSounds()) ...sounds.values,
        for (final sounds in _animationSounds()) ...sounds,
        ...AudioEventListener.defaultSounds.values,
        ..._screenSounds,
      };
      final bundled = valueOf(await reader.list('assets/audio/sfx'));

      // Act
      final files = {
        for (final id in ids) id: PluginSoundPlayer.effectFileOf(id),
      };

      // Assert
      expect(ids, isNotEmpty);
      for (final MapEntry(:key, :value) in files.entries) {
        expect(bundled, contains(value), reason: 'the sound "$key"');
      }
    });

    test('should_bundle_no_unused_file_when_the_sounds_are_listed', () async {
      // Arrange
      final used = {
        for (final sounds in _declaredSounds())
          for (final id in sounds.values) PluginSoundPlayer.effectFileOf(id),
        for (final sounds in _animationSounds())
          for (final id in sounds) PluginSoundPlayer.effectFileOf(id),
        for (final id in AudioEventListener.defaultSounds.values)
          PluginSoundPlayer.effectFileOf(id),
        for (final id in _screenSounds) PluginSoundPlayer.effectFileOf(id),
      };
      final allowed = {
        for (final id in _notUsedYet) PluginSoundPlayer.effectFileOf(id),
      };

      // Act
      final bundled = valueOf(await reader.list('assets/audio/sfx')).toSet();
      final unused = bundled.difference(used).difference(allowed);

      // Assert
      expect(unused, isEmpty);
    });

    test('should_load_audio_data_when_a_declared_sound_is_read', () async {
      // Arrange
      final files = {
        for (final sounds in _declaredSounds())
          for (final id in sounds.values) PluginSoundPlayer.effectFileOf(id),
        for (final sounds in _animationSounds())
          for (final id in sounds) PluginSoundPlayer.effectFileOf(id),
      };

      // Act
      final loaded = [for (final file in files) await rootBundle.load(file)];

      // Assert
      for (final data in loaded) {
        expect(data.lengthInBytes, greaterThan(44));
      }
    });

    // should_have_a_file_when_a_track_is_listed
    test('should_have_a_file_when_a_track_is_listed', () async {
      // Arrange
      final bundled = valueOf(await reader.list('assets/audio/music'));

      // Act
      final files = [for (final track in MusicTracks.all) track.file];

      // Assert
      expect(files, hasLength(3));
      for (final file in files) {
        expect(bundled, contains(file));
      }
    });

    test('should_bundle_only_the_listed_tracks_when_music_is_listed', () async {
      // Arrange
      final listed = {for (final track in MusicTracks.all) track.file};

      // Act
      final bundled = valueOf(await reader.list('assets/audio/music'));

      // Assert
      expect(bundled.toSet(), listed);
    });

    test('should_bundle_an_ogg_file_when_a_track_is_read', () async {
      // Arrange
      final file = MusicTracks.all.first.file;

      // Act
      final data = await rootBundle.load(file);

      // Assert
      final header = data.buffer.asUint8List(0, 4);
      expect(String.fromCharCodes(header), 'OggS');
    });
  });

  group('bundled levels', () {
    test(
      'should_find_the_25_level_files_when_the_folders_are_listed',
      () async {
        // Arrange

        // Act
        final fit = valueOf(await reader.list('assets/levels/hexa-fit'));
        final sort = valueOf(await reader.list('assets/levels/hexa-sort'));

        // Assert
        expect(fit, hasLength(15));
        expect(sort, hasLength(10));
        expect(
          [...fit, ...sort].every((path) => path.endsWith('.json')),
          isTrue,
        );
      },
    );

    test('should_read_every_level_when_the_asset_source_lists_them', () async {
      // Arrange
      final source = AssetLevelSource(reader);

      // Act
      final fit = valueOf(await source.levelsOf(const GameId('hexa-fit')));
      final sort = valueOf(await source.levelsOf(const GameId('hexa-sort')));

      // Assert
      expect(fit, hasLength(15));
      expect(sort, hasLength(10));
    });

    test('should_find_no_levels_when_the_game_has_no_folder', () async {
      // Arrange
      final source = AssetLevelSource(reader);

      // Act
      final lines = valueOf(await source.levelsOf(const GameId('hexa-lines')));

      // Assert
      expect(lines, isEmpty);
    });
  });
}
