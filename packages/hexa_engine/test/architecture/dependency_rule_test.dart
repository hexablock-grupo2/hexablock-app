import 'dart:io';

import 'package:test/test.dart';

import '../support/package_root.dart';

/// The URIs of the `import` and `export` directives of [file].
List<String> directivesOf(File file) {
  final directive = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');
  return [
    for (final line in file.readAsLinesSync())
      if (directive.firstMatch(line) case final match?) match.group(1)!,
  ];
}

void main() {
  late Directory root;

  setUpAll(() async => root = await packageRoot());

  group('layer 1 dependency rule', () {
    test('should_find_the_engine_sources_when_scanning_lib', () {
      // Arrange
      final files = libSources(root);

      // Act
      final count = files.length;

      // Assert
      expect(count, greaterThan(50));
    });

    test(
      'should_import_only_hexa_common_meta_and_dart_core_when_scanning_lib',
      () {
        // Arrange
        final allowedPackages = {'hexa_common', 'meta'};
        final allowedDartLibraries = {'dart:core', 'dart:math'};
        final forbidden = <String>[];

        // Act
        for (final file in libSources(root)) {
          for (final uri in directivesOf(file)) {
            final allowed = switch (uri) {
              _ when uri.startsWith('package:') => allowedPackages.contains(
                uri.substring('package:'.length).split('/').first,
              ),
              _ when uri.startsWith('dart:') => allowedDartLibraries.contains(
                uri,
              ),
              _ => !uri.contains(':'),
            };
            if (!allowed) {
              forbidden.add('${file.path} imports $uri');
            }
          }
        }

        // Assert
        expect(forbidden, isEmpty);
      },
    );

    test(
      'should_not_depend_on_flutter_or_outer_layers_when_reading_pubspec',
      () {
        // Arrange
        final pubspec = File('${root.path}/pubspec.yaml').readAsStringSync();

        // Act
        final dependsOnOuterLayer = RegExp(
          r'^\s*(flutter|hexa_variants|hexa_application|hexa_adapters)\s*:',
          multiLine: true,
        ).hasMatch(pubspec);

        // Assert
        expect(dependsOnOuterLayer, isFalse);
      },
    );
  });
}
