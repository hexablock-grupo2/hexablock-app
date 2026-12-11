import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexablock_app/frameworks/platform/bundle_asset_reader.dart';

import '../../support/results.dart';

/// A bundle with the given files and the manifest that lists them.
class _MapBundle extends AssetBundle {
  _MapBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage({
        for (final path in files.keys)
          path: [
            {'asset': path},
          ],
      })!;
    }
    final text = files[key];
    if (text == null) {
      throw FlutterError('Unable to load asset: "$key".');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));
  }
}

/// A bundle that cannot read anything.
class _BrokenBundle extends AssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      throw FlutterError('Unable to load asset: "$key".');
}

void main() {
  group('BundleAssetReader list', () {
    final bundle = _MapBundle({
      'assets/levels/hexa-fit/a.json': '{}',
      'assets/levels/hexa-fit/b.json': '{}',
      'assets/levels/hexa-fit/extra/c.json': '{}',
      'assets/levels/hexa-fit-old/d.json': '{}',
      'assets/audio/music/guitar.ogg': 'OggS',
    });

    test(
      'should_list_only_the_files_of_the_folder_when_it_has_subfolders',
      () async {
        // Arrange
        final reader = BundleAssetReader(bundle);

        // Act
        final paths = valueOf(await reader.list('assets/levels/hexa-fit'));

        // Assert
        expect(
          paths,
          unorderedEquals([
            'assets/levels/hexa-fit/a.json',
            'assets/levels/hexa-fit/b.json',
          ]),
        );
      },
    );

    test(
      'should_list_the_same_files_when_the_folder_ends_with_a_slash',
      () async {
        // Arrange
        final reader = BundleAssetReader(bundle);

        // Act
        final paths = valueOf(await reader.list('assets/levels/hexa-fit/'));

        // Assert
        expect(paths, hasLength(2));
      },
    );

    test('should_list_nothing_when_the_folder_does_not_exist', () async {
      // Arrange
      final reader = BundleAssetReader(bundle);

      // Act
      final paths = valueOf(await reader.list('assets/levels/hexa-lines'));

      // Assert
      expect(paths, isEmpty);
    });

    test(
      'should_fail_with_unreadable_data_when_the_manifest_cannot_be_read',
      () async {
        // Arrange
        final reader = BundleAssetReader(_BrokenBundle());

        // Act
        final result = await reader.list('assets/levels/hexa-fit');

        // Assert
        expect(errorOf(result), AdapterErrors.unreadableData);
      },
    );
  });

  group('BundleAssetReader readText', () {
    test('should_read_the_text_when_the_file_is_bundled', () async {
      // Arrange
      final reader = BundleAssetReader(
        _MapBundle({'assets/a.json': '{"id":1}'}),
      );

      // Act
      final text = valueOf(await reader.readText('assets/a.json'));

      // Assert
      expect(text, '{"id":1}');
    });

    test(
      'should_fail_with_unreadable_data_when_the_file_is_not_bundled',
      () async {
        // Arrange
        final reader = BundleAssetReader(_MapBundle({}));

        // Act
        final result = await reader.readText('assets/missing.json');

        // Assert
        expect(errorOf(result), AdapterErrors.unreadableData);
      },
    );
  });
}
