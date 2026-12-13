import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_themes.dart';

// A theme is data. Only lib/frameworks/theme/ may name one, so a new theme is
// one entry of the list and no drawing code ever asks which theme is on.

/// The themes that [source] names.
List<String> namedThemes(String source) => [
  for (final theme in hexaThemes)
    if (RegExp("['\"]${theme.id}['\"]").hasMatch(source)) theme.id,
];

void main() {
  test('should_name_no_theme_when_the_code_that_draws_is_scanned', () {
    // Arrange
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) {
          final path = file.path.replaceAll('\\', '/');
          return path.endsWith('.dart') &&
              !path.contains('/generated/') &&
              !path.startsWith('lib/frameworks/theme/');
        })
        .toList();

    // Act
    final offenders = [
      for (final file in files)
        for (final id in namedThemes(file.readAsStringSync()))
          '${file.path}: names $id',
    ];

    // Assert
    expect(files.length, greaterThan(20));
    expect(offenders, isEmpty);
  });

  test('should_flag_a_theme_when_its_id_is_compared', () {
    // Arrange
    const source = "if (theme.id == 'paper') {}";

    // Act
    final found = namedThemes(source);

    // Assert
    expect(found, ['paper']);
  });
}
