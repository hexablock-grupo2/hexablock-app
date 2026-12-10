import 'dart:io';
import 'dart:isolate';

import 'package:test/test.dart';

// The layer rule of the statement: layer 2 depends only on layer 1 (the
// engine) and never names a variant. The test reads the source files of the
// package, so a wrong import fails here before it fails in review.

const _allowedPackages = {'hexa_common', 'hexa_engine', 'meta'};

// Pure Dart only: no dart:io, dart:ui or Flutter.
const _allowedDartLibraries = {'dart:async', 'dart:core'};

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

Future<List<File>> _sourceFiles() async {
  final barrel = await Isolate.resolvePackageUri(
    Uri.parse('package:hexa_application/hexa_application.dart'),
  );
  return Directory.fromUri(barrel!.resolve('./'))
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();
}

void main() {
  group('hexa_application architecture', () {
    test(
      'should_import_only_the_engine_and_common_packages_when_scanned',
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

    test('should_name_no_variant_when_use_cases_are_generic', () async {
      // Arrange
      final files = await _sourceFiles();
      final variantNames = RegExp(
        r'hexa[-_ ]?(lines|fit|sort|merge)',
        caseSensitive: false,
      );

      // Act
      final offenders = [
        for (final file in files)
          if (variantNames.hasMatch(file.readAsStringSync())) file.path,
      ];

      // Assert
      expect(offenders, isEmpty);
    });
  });
}
