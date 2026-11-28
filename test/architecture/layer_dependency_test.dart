import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'import_rules.dart';

void main() {
  test('should_find_no_forbidden_imports_when_scanning_adapters_layer', () {
    // Arrange
    final adapters = Directory('lib/adapters');
    final files = adapters.existsSync()
        ? adapters
              .listSync(recursive: true)
              .whereType<File>()
              .where((file) => file.path.endsWith('.dart'))
              .toList()
        : <File>[];

    // Act
    final violations = [
      for (final file in files)
        ...findLayerViolations(
          filePath: file.path.replaceAll(r'\', '/'),
          source: file.readAsStringSync(),
        ),
    ];

    // Assert
    expect(
      violations,
      isEmpty,
      reason:
          'lib/adapters is layer 3 and must stay pure Dart (ADR-0002, '
          'ADR-0004):\n${violations.join('\n')}',
    );
  });
}
