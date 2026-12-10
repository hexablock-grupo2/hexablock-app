import 'dart:io';
import 'dart:isolate';

import 'package:test/test.dart';

// The layer rule of the statement: layer 3 depends on the inner layers and
// on the libraries it adapts, and never on Flutter, a screen or the app's
// own `lib/`. The test reads the source files of the package.

const _allowedPackages = {
  'hexa_application',
  'hexa_common',
  'hexa_engine',
  'hexa_variants',
  'meta',
};

const _allowedDartLibraries = {'dart:convert', 'dart:async'};

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

Future<List<File>> _sourceFiles() async {
  final barrel = await Isolate.resolvePackageUri(
    Uri.parse('package:hexa_adapters/hexa_adapters.dart'),
  );
  return Directory.fromUri(barrel!.resolve('./'))
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();
}

void main() {
  group('hexa_adapters architecture', () {
    test(
      'should_import_only_inner_layers_and_adapted_libraries_when_scanned',
      () async {
        // Arrange
        final files = await _sourceFiles();

        // Act
        final forbidden = <String>[];
        for (final file in files) {
          for (final match in _directive.allMatches(file.readAsStringSync())) {
            final target = match.group(1)!;
            final isRelative = !target.contains(':');
            final isAllowed =
                isRelative ||
                _allowedDartLibraries.contains(target) ||
                (target.startsWith('package:') &&
                    _allowedPackages.contains(
                      target.substring(8).split('/').first,
                    ));
            if (!isAllowed) {
              forbidden.add('${file.path}: $target');
            }
          }
        }

        // Assert
        expect(files, isNotEmpty);
        expect(forbidden, isEmpty);
      },
    );

    test('should_not_import_flutter_when_layer_is_pure_dart', () async {
      // Arrange
      final files = await _sourceFiles();

      // Act
      final offenders = [
        for (final file in files)
          if (file.readAsStringSync().contains('package:flutter/')) file.path,
      ];

      // Assert
      expect(offenders, isEmpty);
    });
  });
}
