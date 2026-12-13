import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The generic screens know no variant. Only the composition root
// (lib/main.dart and lib/frameworks/di/) may import the variants package or a
// variant module, and no other file may name a game by its id. A new variant
// then adds data and a module, never an edit to a screen.

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

final _variantImport = RegExp(
  r'package:hexa_variants/|hexa_(?:lines|fit|sort|merge)_module\.dart',
);

final _variantModule = RegExp(r'\bHexa(?:Lines|Fit|Sort|Merge)Module\b');

final _gameIdLiteral = RegExp(r'''['"]hexa-(?:lines|fit|sort|merge)['"]''');

bool _isCompositionRoot(String path) {
  final normal = path.replaceAll('\\', '/');
  return normal == 'lib/main.dart' || normal.startsWith('lib/frameworks/di/');
}

/// What in [source] a screen must not do.
List<String> violations(String source) {
  final found = <String>[];
  for (final match in _directive.allMatches(source)) {
    final target = match.group(1)!;
    if (_variantImport.hasMatch(target)) {
      found.add('imports $target');
    }
  }
  if (_variantModule.hasMatch(source)) {
    found.add('names a variant module');
  }
  if (_gameIdLiteral.hasMatch(source)) {
    found.add('names a game id');
  }
  return found;
}

List<File> _libFiles() =>
    Directory('lib').listSync(recursive: true).whereType<File>().where((file) {
      final path = file.path.replaceAll('\\', '/');
      return path.endsWith('.dart') && !path.contains('/generated/');
    }).toList();

void main() {
  group('app architecture', () {
    test('should_find_the_source_files_when_scanning_lib', () {
      // Arrange
      final files = _libFiles();

      // Act
      final paths = files.map((file) => file.path.replaceAll('\\', '/'));

      // Assert
      expect(paths, contains('lib/main.dart'));
      expect(files.length, greaterThan(20));
    });

    test('should_keep_variants_out_of_the_screens_when_lib_is_scanned', () {
      // Arrange
      final files = _libFiles().where((f) => !_isCompositionRoot(f.path));

      // Act
      final offenders = <String>[
        for (final file in files)
          for (final problem in violations(file.readAsStringSync()))
            '${file.path}: $problem',
      ];

      // Assert
      expect(offenders, isEmpty);
    });
  });

  group('scanner', () {
    test('should_flag_the_variants_package_when_it_is_imported', () {
      // Arrange
      const source = "import 'package:hexa_variants/hexa_variants.dart';";

      // Act
      final found = violations(source);

      // Assert
      expect(found, ['imports package:hexa_variants/hexa_variants.dart']);
    });

    test('should_flag_a_variant_module_when_it_is_named', () {
      // Arrange
      const source = 'final module = HexaFitModule();';

      // Act
      final found = violations(source);

      // Assert
      expect(found, ['names a variant module']);
    });

    test('should_flag_a_game_id_when_it_is_compared', () {
      // Arrange
      const source = "if (id.value == 'hexa-sort') {}";

      // Act
      final found = violations(source);

      // Assert
      expect(found, ['names a game id']);
    });

    test('should_allow_a_text_key_when_it_holds_a_game_id', () {
      // Arrange
      const source = "const key = 'variant.hexa-sort.title';";

      // Act
      final found = violations(source);

      // Assert
      expect(found, isEmpty);
    });

    test('should_allow_the_adapters_barrel_when_it_is_imported', () {
      // Arrange
      const source = "import 'package:hexa_adapters/hexa_adapters.dart';";

      // Act
      final found = violations(source);

      // Assert
      expect(found, isEmpty);
    });

    test('should_exempt_only_main_and_di_when_choosing_the_root', () {
      // Arrange
      const paths = {
        'lib/main.dart': true,
        'lib/frameworks/di/app_composition.dart': true,
        'lib/frameworks/presentation/home/home_screen.dart': false,
        'lib/frameworks/navigation/app_navigator.dart': false,
      };

      // Act
      final answers = {for (final p in paths.keys) p: _isCompositionRoot(p)};

      // Assert
      expect(answers, paths);
    });
  });
}
