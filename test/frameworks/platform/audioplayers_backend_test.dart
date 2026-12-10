import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/platform/audioplayers_backend.dart';
import 'package:hexablock_app/frameworks/platform/plugin_sound_player.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  // Only the file lookup can run here: playing needs a device.
  group('AudioplayersBackend files', () {
    late Directory temp;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('hexablock_audio_');
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async =>
            call.method == 'getTemporaryDirectory' ? temp.path : null,
      );
    });

    tearDown(() {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        null,
      );
      temp.deleteSync(recursive: true);
    });

    test('should_load_the_bundled_file_when_given_its_pubspec_path', () async {
      // Arrange
      final backend = AudioplayersBackend();
      final file = PluginSoundPlayer.effectFileOf('place');

      // Act
      final uri = await backend.cache.load(file);

      // Assert
      final header = File.fromUri(uri).readAsBytesSync().sublist(0, 4);
      expect(String.fromCharCodes(header), 'RIFF');
    });

    test('should_load_the_music_loop_when_given_its_pubspec_path', () async {
      // Arrange
      final backend = AudioplayersBackend(volume: 0.4);
      final file = PluginSoundPlayer.musicFileOf(PluginSoundPlayer.musicId);

      // Act
      final uri = await backend.cache.load(file);

      // Assert
      final header = File.fromUri(uri).readAsBytesSync().sublist(0, 4);
      expect(String.fromCharCodes(header), 'RIFF');
    });
  });
}
