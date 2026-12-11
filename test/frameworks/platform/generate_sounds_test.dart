import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Runs the sound generator (without the music) into a new temporary folder
/// and returns the `sfx` folder it wrote.
Directory _generate() {
  final out = Directory.systemTemp.createTempSync('hexablock_sounds_');
  addTearDown(() => out.deleteSync(recursive: true));
  final result = Process.runSync('python3', [
    '-I',
    'tool/generate_sounds.py',
    '--no-music',
    out.path,
  ]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return Directory('${out.path}/sfx');
}

/// The effect files the generator must make.
const _effects = [
  'pick.wav',
  'place.wav',
  'fit-place.wav',
  'fit-remove.wav',
  'turn.wav',
  'step-1.wav',
  'step-2.wav',
  'step-3.wav',
  'step-4.wav',
  'step-5.wav',
  'step-6.wav',
  'step-7.wav',
  'step-8.wav',
  'spawn.wav',
  'complete.wav',
  'rejected.wav',
  'warn.wav',
  'win.wav',
  'lose.wav',
];

List<String> _namesIn(Directory folder) => [
  for (final file in folder.listSync()) file.uri.pathSegments.last,
];

/// The 16-bit samples of a WAV file, scaled to -1..1 (the header is 44 bytes).
List<double> _samplesOf(File file) {
  final bytes = file.readAsBytesSync();
  final data = ByteData.sublistView(Uint8List.fromList(bytes), 44);
  return [
    for (var i = 0; i < data.lengthInBytes; i += 2)
      data.getInt16(i, Endian.little) / 32768,
  ];
}

void main() {
  group('sound generator', () {
    test('should_make_the_same_bytes_when_run_twice', () {
      // Arrange
      final first = _generate();

      // Act
      final second = _generate();

      // Assert
      final names = _namesIn(first);
      expect(names, containsAll(_effects));
      for (final name in names) {
        expect(
          File('${second.path}/$name').readAsBytesSync(),
          File('${first.path}/$name').readAsBytesSync(),
          reason: name,
        );
      }
    });

    test('should_not_clip_or_click_when_an_effect_is_made', () {
      // Arrange
      final folder = _generate();

      // Act
      final files = folder.listSync().whereType<File>().toList();

      // Assert
      expect(_namesIn(folder), containsAll(_effects));
      for (final file in files) {
        final samples = _samplesOf(file);
        final peak = samples
            .map((s) => s.abs())
            .reduce((a, b) => a > b ? a : b);
        expect(peak, lessThanOrEqualTo(0.9), reason: file.path);
        expect(peak, greaterThan(0.3), reason: file.path);
        expect(samples.first.abs(), lessThan(0.001), reason: file.path);
        expect(samples.last.abs(), lessThan(0.001), reason: file.path);
      }
    });
  });
}
